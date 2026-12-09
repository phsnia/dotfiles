pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

import qs.Data as Dat

Singleton {
  id: root

  property string errorMessage: ""
  readonly property string configPath: `${Quickshell.env("HOME")}/.config/gammastep/config.ini`

  function setEyeMode(enabled: bool) {
    Dat.Config.data.displayEyeMode = enabled;
    if (enabled) {
      applyTemperature();
    } else {
      run(true);
    }
  }

  function setTemperature(temperature: real) {
    Dat.Config.data.displayTemperature = Math.round(temperature / 100) * 100;
    if (Dat.Config.data.displayEyeMode) {
      applyTemperature();
    }
  }

  function applyTemperature() {
    run(false);
  }

  function run(reset: bool) {
    errorMessage = "";
    gammaProcess.resetting = reset;
    if (gammaProcess.running) {
      gammaProcess.restartPending = true;
      gammaProcess.running = false;
    } else if (!gammaProcess.restartPending) {
      gammaProcess.running = true;
    }
  }

  Component.onCompleted: {
    if (Dat.Config.data.displayEyeMode) {
      applyTemperature();
    }
  }

  Process {
    id: gammaProcess

    property bool resetting: false
    property bool restartPending: false

    command: resetting
      ? ["gammastep", "-v", "-c", root.configPath, "-o", "-x"]
      : ["gammastep", "-v", "-c", root.configPath, "-o", "-O", `${Dat.Config.data.displayTemperature}`]
    running: false

    onExited: (exitCode, exitStatus) => {
      if (restartPending) {
        restartPending = false;
        root.errorMessage = "";
        gammaProcess.running = true;
      } else if (exitCode !== 0 && !root.errorMessage) {
        root.errorMessage = `Gammastep failed (exit code ${exitCode}).`;
      }
    }

    stderr: SplitParser {
      onRead: line => {
        if (line.includes("support gamma adjustment")) {
          console.error(`[Gammastep] ${line}`);
          root.errorMessage = "This display does not support gamma adjustment through Wayland.";
          gammaProcess.running = false;
        } else if (line.startsWith("Warning:") || line.startsWith("Error:")) {
          console.error(`[Gammastep] ${line}`);
          root.errorMessage = line;
          gammaProcess.running = false;
        } else {
          console.log(`[Gammastep] ${line}`);
        }
      }
    }
  }
}
