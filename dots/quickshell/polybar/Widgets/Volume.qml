import QtQuick
import qs.Data as Dat
import qs.Generics as Gen

Item {
  implicitWidth: row.implicitWidth
  implicitHeight: row.implicitHeight

  Row {
    id: row
    spacing: 4
    Gen.BarText {
      font.family: Dat.Theme.fontIcon
      font.pointSize: Dat.Theme.iconSize
      text: Dat.Audio.muted ? "\uf026" : Dat.Audio.percent < 50 ? "\uf027" : "\uf028"
    }
    Gen.BarText { text: Dat.Audio.percent + "%" }
  }

  MouseArea {
    anchors.fill: parent
    onClicked: Dat.Audio.toggleMute()
    onWheel: wheel => Dat.Audio.step(wheel.angleDelta.y > 0 ? 0.05 : -0.05)
  }
}
