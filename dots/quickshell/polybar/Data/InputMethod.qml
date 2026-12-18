pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
  id: root

  property string current: ""
  readonly property string label: current === "" ? "--" : current === "lotus" ? "VI" : "EN"

  function toggle() { toggler.running = true }

  Process {
    id: query
    command: ["fcitx5-remote", "-n"]
    stdout: StdioCollector { onStreamFinished: root.current = text.trim() }
  }

  Process {
    id: toggler
    command: ["fcitx5-remote", "-t"]
    onExited: query.running = true
  }

  Timer {
    interval: 500
    running: true
    repeat: true
    triggeredOnStart: true
    onTriggered: query.running = true
  }
}
