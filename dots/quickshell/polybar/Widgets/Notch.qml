import QtQuick
import qs.Data as Dat

Item {
  implicitWidth: clock.implicitWidth + Dat.Theme.notchPadding * 2
  implicitHeight: Dat.Theme.barHeight
  signal clicked()

  Rectangle {
    anchors.fill: parent
    radius: Dat.Theme.notchRadius
    color: Dat.Theme.notchColor
  }
  // squares off the top corners so only the bottom is rounded
  Rectangle {
    width: parent.width
    height: Dat.Theme.notchRadius
    color: Dat.Theme.notchColor
  }

  MouseArea { anchors.fill: parent; onClicked: parent.clicked() }

  Clock {
    id: clock
    anchors.centerIn: parent
  }
}
