import { execFile, spawn } from "node:child_process";
import { createHash } from "node:crypto";
import { createInterface } from "node:readline";
import { readFile } from "node:fs/promises";
import { homedir } from "node:os";
import { setTimeout as delay } from "node:timers/promises";

const configPath = `${homedir()}/.config/obs-studio/plugin_config/obs-websocket/config.json`;
const config = JSON.parse(await readFile(configPath, "utf8"));
const port = config.server_port ?? 4455;
const password = config.server_password ?? "";
let lastRecording;
let lastError;
let activeSocket;
let identified = false;
let requestId = 0;
let obsLaunchInProgress = false;
let pendingRequests = [];
let pendingRequestTimer;

if (config.auth_required && !password) {
  throw new Error("OBS WebSocket authentication is enabled but no password is configured");
}

function publish(recording) {
  if (recording !== lastRecording) {
    lastRecording = recording;
    process.stdout.write(`${JSON.stringify({ recording })}\n`);
  }
}

function reportError(message) {
  if (message !== lastError) {
    lastError = message;
    process.stderr.write(`${message}\n`);
  }
}

function hashBase64(value) {
  return createHash("sha256").update(value).digest("base64");
}

function createAuthentication(salt, challenge) {
  const secret = hashBase64(password + salt);
  return hashBase64(secret + challenge);
}

function isConnected() {
  return identified && activeSocket?.readyState === WebSocket.OPEN;
}

function sendRequest(requestType) {
  if (!isConnected()) {
    reportError(`Cannot send ${requestType}: OBS WebSocket is not connected`);
    return;
  }

  activeSocket.send(JSON.stringify({
    op: 6,
    d: {
      requestType,
      requestId: `kururu-${++requestId}`
    }
  }));
}

function clearPendingRequests() {
  clearTimeout(pendingRequestTimer);
  pendingRequestTimer = undefined;
  pendingRequests = [];
  obsLaunchInProgress = false;
}

function waitForConnection(requestType, timeout, errorMessage) {
  if (!pendingRequests.includes(requestType)) {
    pendingRequests.push(requestType);
  }
  if (pendingRequestTimer) {
    return;
  }

  pendingRequestTimer = setTimeout(() => {
    pendingRequestTimer = undefined;
    pendingRequests = [];
    obsLaunchInProgress = false;
    reportError(errorMessage);
  }, timeout);
}

function flushPendingRequests() {
  if (!isConnected()) {
    return;
  }

  const requests = pendingRequests;
  clearPendingRequests();
  for (const requestType of requests) {
    sendRequest(requestType);
  }
}

function obsIsRunning() {
  return new Promise((resolve, reject) => {
    execFile("pgrep", ["-x", "obs"], error => {
      if (!error) {
        resolve(true);
      } else if (error.code === 1) {
        resolve(false);
      } else {
        reject(error);
      }
    });
  });
}

async function handleCommand(requestType) {
  if (requestType !== "StartRecord" && requestType !== "StartStream") {
    reportError(`Unsupported OBS request: ${requestType}`);
    return;
  }
  if (isConnected()) {
    sendRequest(requestType);
    return;
  }
  if (obsLaunchInProgress) {
    waitForConnection(requestType, 30000, "OBS started but its WebSocket did not connect");
    return;
  }

  let running;
  try {
    running = await obsIsRunning();
  } catch (error) {
    reportError(`Unable to check whether OBS is running: ${error.message}`);
    return;
  }

  if (isConnected()) {
    sendRequest(requestType);
    return;
  }
  if (obsLaunchInProgress) {
    waitForConnection(requestType, 30000, "OBS started but its WebSocket did not connect");
    return;
  }
  if (running) {
    waitForConnection(requestType, 10000, "OBS is running but its WebSocket is not connected");
    return;
  }

  obsLaunchInProgress = true;
  waitForConnection(requestType, 30000, "OBS started but its WebSocket did not connect");
  try {
    const obs = spawn("obs", [], { detached: true, stdio: "ignore" });
    obs.once("error", error => {
      if (obsLaunchInProgress) {
        clearPendingRequests();
        reportError(`Unable to launch OBS: ${error.message}`);
      }
    });
    obs.once("exit", (code, signal) => {
      if (obsLaunchInProgress) {
        clearPendingRequests();
        reportError(`OBS exited before connecting${signal ? ` (${signal})` : ` with code ${code}`}`);
      }
    });
    obs.unref();
  } catch (error) {
    clearPendingRequests();
    reportError(`Unable to launch OBS: ${error.message}`);
  }
}

createInterface({ input: process.stdin }).on("line", line => {
  try {
    const { requestType } = JSON.parse(line);
    void handleCommand(requestType);
  } catch (error) {
    reportError(`Invalid OBS command: ${error.message}`);
  }
});

async function connect() {
  await new Promise(resolve => {
    let socket;
    let statusTimer;
    let finished = false;

    const finish = () => {
      if (finished) {
        return;
      }
      finished = true;
      clearInterval(statusTimer);
      if (activeSocket === socket) {
        activeSocket = undefined;
        identified = false;
      }
      publish(false);
      resolve();
    };

    try {
      socket = new WebSocket(`ws://127.0.0.1:${port}`);
    } catch (error) {
      reportError(`Unable to connect to OBS WebSocket: ${error.message}`);
      finish();
      return;
    }

    socket.addEventListener("open", () => {
      lastError = undefined;
    });

    socket.addEventListener("error", () => {
      reportError("OBS WebSocket connection failed");
    });

    socket.addEventListener("close", event => {
      if (event.code !== 1000 && event.code !== 1001 && !lastError) {
        reportError(`OBS WebSocket closed (${event.code}): ${event.reason || "no reason given"}`);
      }
      finish();
    });

    socket.addEventListener("message", event => {
      let message;
      try {
        message = JSON.parse(event.data);
      } catch (error) {
        reportError(`Invalid OBS WebSocket message: ${error.message}`);
        socket.close();
        return;
      }

      if (message.op === 0) {
        const identify = { rpcVersion: message.d.rpcVersion, eventSubscriptions: 0 };
        if (message.d.authentication) {
          identify.authentication = createAuthentication(
            message.d.authentication.salt,
            message.d.authentication.challenge
          );
        }
        socket.send(JSON.stringify({ op: 1, d: identify }));
      } else if (message.op === 2 && !identified) {
        activeSocket = socket;
        identified = true;
        lastError = undefined;
        sendRequest("GetRecordStatus");
        statusTimer = setInterval(() => sendRequest("GetRecordStatus"), 1000);
        flushPendingRequests();
      } else if (message.op === 7) {
        if (message.d.requestType === "GetRecordStatus") {
          if (message.d.requestStatus.result && typeof message.d.responseData?.outputActive === "boolean") {
            publish(message.d.responseData.outputActive);
          } else {
            reportError("OBS did not return recording status");
          }
        } else if (!message.d.requestStatus.result) {
          reportError(`${message.d.requestType} failed: ${message.d.requestStatus.comment || "request rejected"}`);
        } else {
          lastError = undefined;
        }
      }
    });
  });
}

while (true) {
  await connect();
  await delay(2000);
}
