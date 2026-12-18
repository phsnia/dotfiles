import Quickshell
import Quickshell.X11
import qs.Containers as Con
import qs.Data as Dat

Scope {
  XPanelWindow {
    id: panel
    anchors.top: true
    anchors.left: true
    anchors.right: true
    implicitHeight: Dat.Theme.barHeight
    color: Dat.Theme.bg
    exclusiveZone: Dat.Theme.barHeight
    aboveWindows: true
    focusable: false

    Con.TopBar {
      anchors.fill: parent
      onNotchClicked: notchPanel.open = !notchPanel.open
    }
  }

  Con.NotchPanel {
    id: notchPanel
    anchor.window: panel
    anchor.rect.x: (panel.width - width) / 2
    anchor.rect.y: Dat.Theme.barHeight
  }
}
