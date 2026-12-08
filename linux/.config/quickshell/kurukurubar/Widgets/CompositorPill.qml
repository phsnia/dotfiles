import QtQuick
import QtQuick.Layouts

import qs.Data as Dat
import qs.Generics as Gen

Rectangle {
  id: root

  color: Dat.Colors.current.primary_container
  implicitHeight: 20
  implicitWidth: content.implicitWidth + 16
  radius: height / 2

  RowLayout {
    id: content

    anchors.centerIn: parent
    spacing: 6

    Text {
      color: Dat.Colors.current.on_primary_container
      font.family: Dat.Config.data.fontFamily
      font.pointSize: 10
      text: Dat.Workspaces.compositorName
      verticalAlignment: Text.AlignVCenter
    }
  }

  Gen.MouseArea {
    acceptedButtons: Qt.LeftButton | Qt.MiddleButton
    layerColor: Dat.Colors.current.on_primary_container
    onClicked: mouse => {
      if (mouse.button == Qt.MiddleButton) {
        Dat.SessionActions.leaveCompositor();
        return;
      }
      if (Dat.Globals.notchState == "FULLY_EXPANDED" && Dat.Globals.swipeIndex == 2) {
        Dat.Globals.notchState = "EXPANDED";
      } else {
        Dat.Globals.notchState = "FULLY_EXPANDED";
        Dat.Globals.swipeIndex = 2;
      }
    }
  }
}
