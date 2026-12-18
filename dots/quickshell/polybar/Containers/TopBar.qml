import QtQuick
import qs.Data as Dat
import qs.Widgets as Wid

Item {
  signal notchClicked()

  Row {
    anchors.left: parent.left
    anchors.leftMargin: 2
    anchors.verticalCenter: parent.verticalCenter
    spacing: 6

    Wid.Workspaces {}
    Wid.MusicPlayer {}
  }

  Wid.Notch {
    anchors.centerIn: parent
    onClicked: parent.notchClicked()
  }

  Row {
    anchors.right: parent.right
    anchors.rightMargin: Dat.Theme.margin
    anchors.verticalCenter: parent.verticalCenter
    spacing: 10

    Wid.WindowTitle {}
    Wid.NightLightStatus {}
    Wid.InputMethodStatus {}
    Wid.Volume {}
    Wid.NetworkStatus {}
    Wid.BatteryStatus {}
  }
}
