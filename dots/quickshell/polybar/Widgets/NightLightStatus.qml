import QtQuick
import qs.Data as Dat
import qs.Generics as Gen

Gen.BarText {
  text: Dat.NightLight.label

  MouseArea {
    anchors.fill: parent
    acceptedButtons: Qt.RightButton
    onClicked: Dat.NightLight.toggle()
    onWheel: wheel => Dat.NightLight.step(wheel.angleDelta.y > 0 ? 250 : -250)
  }
}
