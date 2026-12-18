pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
  id: root

  property string title: ""

  readonly property Process proc: Process {
    command: ["sh", Quickshell.shellPath("scripts/window-title.sh")]
    stdout: StdioCollector {
      onStreamFinished: root.title = text.trim()
    }
  }

  readonly property Timer timer: Timer {
    interval: 1000
    running: true
    repeat: true
    triggeredOnStart: true
    onTriggered: root.proc.running = true
  }
}
