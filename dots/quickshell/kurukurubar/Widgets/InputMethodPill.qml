import QtQuick

import qs.Data as Dat
import qs.Generics as Gen

Rectangle {
  id: root

  color: Dat.Colors.current.surface_container_high
  implicitHeight: 20
  implicitWidth: label.implicitWidth + 16
  radius: 20
  visible: Dat.InputMethod.available

  Text {
    id: label

    anchors.centerIn: parent
    color: Dat.InputMethod.active ? Dat.Colors.current.primary : Dat.Colors.current.on_surface
    font.family: Dat.Config.data.fontFamily
    font.pointSize: 10
    text: Dat.InputMethod.label
    verticalAlignment: Text.AlignVCenter
  }

  Gen.MouseArea {
    acceptedButtons: Qt.LeftButton
    layerColor: Dat.InputMethod.active ? Dat.Colors.current.primary : Dat.Colors.current.on_surface
    layerRadius: root.radius
    onClicked: Dat.InputMethod.toggle()
  }
}
