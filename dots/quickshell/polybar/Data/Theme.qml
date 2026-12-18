pragma Singleton
import QtQuick
import Quickshell

Singleton {
  readonly property int barHeight: Config.data.barHeight
  readonly property int margin: 8

  readonly property color bg: "#1d1f21"
  readonly property color fg: "#eeeeee"
  readonly property color active: "#ffffff"
  readonly property color occupied: "#7f8793"
  readonly property color empty: "#4c566a"
  readonly property color urgent: "#bf616a"
  readonly property color notchColor: "#2b2e33"
  readonly property int notchRadius: 10
  readonly property color cardColor: "#3a3e45"
  readonly property int notchPadding: 16

  readonly property string fontText: Config.data.fontText
  readonly property string fontIcon: Config.data.fontIcon
  readonly property int textSize: Config.data.textSize
  readonly property int iconSize: Config.data.iconSize
  readonly property int textNudge: Config.data.textNudge

  readonly property int titleWidth: Config.data.titleWidth
  readonly property int windowTitleWidth: Config.data.windowTitleWidth
}
