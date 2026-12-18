import QtQuick
import qs.Data as Dat

Text {
  signal clicked()

  font.family: Dat.Theme.fontIcon
  font.pointSize: Dat.Theme.iconSize
  color: Dat.Theme.fg
  verticalAlignment: Text.AlignVCenter

  MouseArea { anchors.fill: parent; onClicked: parent.clicked() }
}
