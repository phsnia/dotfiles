import QtQuick
import Quickshell
import qs.Data as Dat
import qs.Widgets as Wid

PopupWindow {
  property bool open: false

  implicitWidth: 300
  implicitHeight: 150
  color: Dat.Theme.notchColor
  visible: open

  Column {
    x: 16; y: 14
    width: parent.width - 32
    spacing: 10

    Wid.Greeting {}
    Wid.MediaCard { width: parent.width }
  }
}
