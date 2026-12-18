import QtQuick
import Quickshell
import qs.Data as Dat
import qs.Generics as Gen

Gen.BarText {
  text: Dat.InputMethod.label

  MouseArea {
    anchors.fill: parent
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    onClicked: mouse => mouse.button === Qt.RightButton
      ? Dat.InputMethod.toggle()
      : Quickshell.execDetached(["fcitx5-lotus-settings"])
  }
}
