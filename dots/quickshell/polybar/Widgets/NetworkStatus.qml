import QtQuick
import Quickshell
import qs.Data as Dat
import qs.Generics as Gen

Gen.BarText {
  text: Dat.Network.label

  MouseArea {
    anchors.fill: parent
    acceptedButtons: Qt.RightButton
    onClicked: Quickshell.execDetached(["alacritty", "--class", "nmtui", "-e", "nmtui"])
  }
}
