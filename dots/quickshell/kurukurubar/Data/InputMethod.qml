pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// fcitx5 exposes no state/IM change signals on DBus, so poll the CLI.
Singleton {
  id: root

  property int state: 0
  property string currentName: ""

  readonly property bool available: root.state !== 0
  readonly property bool active: root.state === 2
  readonly property string label: root.active ? root.shortName(root.currentName) : "EN"

  function shortName(name: string): string {
    if (name.startsWith("keyboard-")) {
      return "EN";
    }
    if (name === "lotus") {
      return "VI";
    }
    return name.toUpperCase();
  }

  function toggle(): void {
    toggleProcess.running = true;
  }

  Process {
    id: poller

    command: ["sh", "-c", "while :; do printf '%s|%s\\n' \"$(fcitx5-remote 2>/dev/null || echo 0)\" \"$(fcitx5-remote -n 2>/dev/null)\"; sleep 0.4; done"]
    running: true

    stdout: SplitParser {
      onRead: line => {
        const parts = line.split("|");
        const parsed = parseInt(parts[0], 10);
        if (!Number.isNaN(parsed)) {
          root.state = parsed;
        }
        root.currentName = parts[1] ?? "";
      }
    }
  }

  Process {
    id: toggleProcess

    command: ["fcitx5-remote", "-t"]
  }
}
