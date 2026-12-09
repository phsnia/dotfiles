import QtQuick
import QtQuick.Layouts
import Quickshell.Wayland

import qs.Data as Dat
import qs.Generics as Gen

Rectangle {
  id: root

  property string outputName: ""

  clip: true
  color: Dat.Colors.current.primary_container
  height: 20
  implicitWidth: 20 + (windowNameText.visible ? workRow.spacing + windowNameText.implicitWidth + 8 : 0)
  radius: 20

  Behavior on implicitWidth {
    NumberAnimation {
      duration: Dat.MaterialEasing.standardDecelTime
      easing.bezierCurve: Dat.MaterialEasing.standardDecel
    }
  }

  RowLayout {
    id: workRow

    anchors.bottom: parent.bottom
    anchors.left: parent.left
    anchors.top: parent.top
    spacing: 5

    Rectangle {
      color: Dat.Colors.current.primary
      implicitHeight: 20
      implicitWidth: 20
      radius: 20

      Text {
        id: workspaceNumText

        anchors.centerIn: parent
        color: Dat.Colors.current.on_primary
        font.pointSize: 10
        font.family: Dat.Config.data.fontFamily
        text: Dat.Workspaces.workspaceForOutput(root.outputName)
      }
    }

    Text {
      id: windowNameText

      color: Dat.Colors.current.on_primary_container
      elide: Text.ElideRight
      font.pointSize: 11
      font.family: Dat.Config.data.fontFamily
      text: Dat.Globals.actWinName.split(".").pop()
      visible: !Dat.Globals.nowPlaying
    }
  }

  Gen.MouseArea {
    layerColor: Dat.Colors.current.on_primary_container
    layerRadius: 20

    onClicked: {
      if (Dat.Globals.notchState == "FULLY_EXPANDED" && Dat.Globals.swipeIndex == 2) {
        Dat.Globals.notchState = "EXPANDED";
      } else {
        Dat.Globals.notchState = "FULLY_EXPANDED";
        Dat.Globals.swipeIndex = 2;
      }
    }
    onWheel: event => {
      const current = Dat.Workspaces.workspaceForOutput(root.outputName);
      const next = current + (event.angleDelta.y > 0 ? -1 : 1);
      if (next >= 1) {
        Dat.Workspaces.setCurrentTag(next);
      }
    }
  }
}
