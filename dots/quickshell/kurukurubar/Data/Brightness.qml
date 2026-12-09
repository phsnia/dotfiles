pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
  id: root

  property string errorMessage: ""
  property int percent: 100
  property int requestedPercent: 100
  property bool ready: false

  function refresh() {
    if (!readProcess.running) {
      errorMessage = "";
      ready = false;
      readProcess.hasValue = false;
      readProcess.running = true;
    }
  }

  function setPercent(value: real) {
    requestedPercent = Math.max(1, Math.min(100, Math.round(value)));
    errorMessage = "";
    ready = false;
    if (setProcess.running) {
      setProcess.restartPending = true;
      setProcess.running = false;
    } else if (!setProcess.restartPending) {
      setProcess.running = true;
    }
  }

  function decrease() {
    errorMessage = "";
    ready = false;
    dec.running = true;
  }

  function increase() {
    errorMessage = "";
    ready = false;
    inc.running = true;
  }

  Component.onCompleted: refresh()

  Process {
    id: readProcess

    property bool hasValue: false

    command: ["brightnessctl", "-c", "backlight", "-m"]
    running: false

    onExited: (exitCode, exitStatus) => {
      if (exitCode !== 0 && !root.errorMessage) {
        root.errorMessage = `Could not read display brightness (exit code ${exitCode}).`;
      } else if (!hasValue && !root.errorMessage) {
        root.errorMessage = "No readable display backlight was found.";
      }
    }

    stdout: SplitParser {
      onRead: line => {
        const fields = line.trim().split(",");
        if (fields.length !== 5) {
          root.errorMessage = "brightnessctl returned invalid output.";
          return;
        }

        const rawPercent = fields[3];
        const value = Number(rawPercent.replace("%", ""));
        if (!Number.isFinite(value) || value < 0 || value > 100) {
          root.errorMessage = "brightnessctl returned an invalid brightness level.";
          return;
        }

        root.percent = Math.max(1, Math.round(value));
        root.ready = true;
        root.errorMessage = "";
        readProcess.hasValue = true;
      }
    }

    stderr: SplitParser {
      onRead: line => {
        console.error(`[Brightness] ${line}`);
        root.errorMessage = line;
      }
    }
  }

  Process {
    id: setProcess

    property bool restartPending: false

    command: ["brightnessctl", "-c", "backlight", "set", `${root.requestedPercent}%`]
    running: false

    onExited: (exitCode, exitStatus) => {
      if (restartPending) {
        restartPending = false;
        root.errorMessage = "";
        setProcess.running = true;
      } else if (exitCode !== 0 && !root.errorMessage) {
        root.errorMessage = `Could not set display brightness (exit code ${exitCode}).`;
      } else {
        if (exitCode === 0) {
          root.refresh();
        }
      }
    }

    stderr: SplitParser {
      onRead: line => {
        console.error(`[Brightness] ${line}`);
        root.errorMessage = line;
      }
    }
  }

  Process {
    id: inc

    command: ["brightnessctl", "-c", "backlight", "set", "1%+"]

    onExited: (exitCode, exitStatus) => {
      if (exitCode !== 0) {
        root.errorMessage = `Could not increase display brightness (exit code ${exitCode}).`;
      } else {
        root.refresh();
      }
    }
  }

  Process {
    id: dec

    command: ["brightnessctl", "-c", "backlight", "set", "1%-"]

    onExited: (exitCode, exitStatus) => {
      if (exitCode !== 0) {
        root.errorMessage = `Could not decrease display brightness (exit code ${exitCode}).`;
      } else {
        root.refresh();
      }
    }
  }
}
