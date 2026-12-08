pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
  id: root

  readonly property bool swaySupported: (Quickshell.env("XDG_CURRENT_DESKTOP") || "").toLowerCase().includes("sway")
  readonly property bool applying: applyProcess.running
  property string applyCommand: ""
  property string errorMessage: ""
  property var outputs: []
  property string selectedOutputName: ""
  property bool refreshPending: false

  readonly property var selectedOutput: root.outputs.find(output => output.name === root.selectedOutputName) ?? null

  function selectOutput(name: string) {
    selectedOutputName = name;
  }

  function refresh() {
    if (!swaySupported) {
      errorMessage = "Display configuration requires Sway.";
      return;
    }

    if (outputProcess.running) {
      refreshPending = true;
    } else {
      outputProcess.running = true;
    }
  }

  function applyOutput(name: string, width: int, height: int, refreshRate: int, scale: real, transform: string, x: int, y: int, enabled: bool) {
    if (applyProcess.running) {
      errorMessage = "A display change is already being applied.";
      return;
    }

    if (!swaySupported) {
      errorMessage = "Display configuration requires Sway.";
      return;
    }

    const output = root.outputs.find(candidate => candidate.name === name);
    if (!output) {
      errorMessage = "The selected display is no longer available.";
      return;
    }

    if (!enabled && output.active && root.outputs.filter(candidate => candidate.active).length <= 1) {
      errorMessage = "At least one display must remain enabled.";
      return;
    }

    if (!Array.isArray(output.modes) || !output.modes.some(mode => mode.width === width && mode.height === height && mode.refresh === refreshRate)) {
      errorMessage = "That resolution and refresh rate are not supported by this display.";
      return;
    }

    const validTransforms = ["normal", "90", "180", "270", "flipped", "flipped-90", "flipped-180", "flipped-270"];
    if (!validTransforms.includes(transform) || !Number.isFinite(scale) || scale <= 0 || !Number.isInteger(x) || !Number.isInteger(y)) {
      errorMessage = "The display settings contain an invalid value.";
      return;
    }

    const escapedName = name.replace(/\\/g, "\\\\").replace(/"/g, "\\\"");
    const outputSelector = `"${escapedName}"`;
    const modeCommand = `output ${outputSelector} mode ${width}x${height}@${(refreshRate / 1000).toFixed(3)}Hz scale ${scale} pos ${x} ${y} transform ${transform}`;
    const powerCommand = `output ${outputSelector} ${enabled ? "enable" : "disable"}`;
    applyCommand = enabled
      ? `${powerCommand}; ${modeCommand}`
      : `${modeCommand}; ${powerCommand}`;
    errorMessage = "";
    applyProcess.running = true;
  }

  Component.onCompleted: refresh()

  Process {
    id: outputProcess

    command: ["swaymsg", "-t", "get_outputs"]
    running: false

    onExited: (exitCode, exitStatus) => {
      if (exitCode !== 0 && !root.errorMessage) {
        root.errorMessage = `Could not read Sway displays (exit code ${exitCode}).`;
      }
      if (root.refreshPending) {
        root.refreshPending = false;
        outputProcess.running = true;
      }
    }

    stdout: StdioCollector {
      waitForEnd: true

      onStreamFinished: {
        try {
          const outputs = JSON.parse(text);
          if (!Array.isArray(outputs)) {
            root.errorMessage = "Sway returned an invalid display list.";
            return;
          }

          root.outputs = outputs;
          if (!outputs.some(output => output.name === root.selectedOutputName)) {
            root.selectedOutputName = outputs.find(output => output.active)?.name ?? outputs[0]?.name ?? "";
          }
          root.errorMessage = "";
        } catch (e) {
          root.errorMessage = "Could not parse Sway display information.";
          console.error(`[Displays] ${e}`);
        }
      }
    }
  }

  Process {
    command: ["swaymsg", "-t", "subscribe", "-m", "[\"output\"]"]
    running: root.swaySupported

    stdout: SplitParser {
      onRead: line => root.refresh()
    }
  }

  Process {
    id: applyProcess

    command: ["swaymsg", "-t", "command", "-r", root.applyCommand]
    running: false

    onExited: (exitCode, exitStatus) => {
      if (exitCode !== 0 && !root.errorMessage) {
        root.errorMessage = `Could not apply display settings (exit code ${exitCode}).`;
      }
    }

    stdout: StdioCollector {
      waitForEnd: true

      onStreamFinished: {
        try {
          const responses = JSON.parse(text);
          const failed = (Array.isArray(responses) ? responses : [responses]).find(response => !response.success);
          if (failed) {
            root.errorMessage = failed.error || "Sway rejected the display settings.";
          } else {
            root.errorMessage = "";
            root.refresh();
          }
        } catch (e) {
          root.errorMessage = "Could not read Sway's response to the display settings.";
          console.error(`[Displays] ${e}`);
        }
      }
    }

    stderr: SplitParser {
      onRead: line => {
        console.error(`[Displays] ${line}`);
        root.errorMessage = line;
      }
    }
  }
}
