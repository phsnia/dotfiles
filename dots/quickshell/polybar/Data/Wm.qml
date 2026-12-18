pragma Singleton
import QtQuick
import Quickshell
import Quickshell.I3

Singleton {
  readonly property var workspaces: I3.workspaces

  function goTo(ws) { ws.activate() }
}
