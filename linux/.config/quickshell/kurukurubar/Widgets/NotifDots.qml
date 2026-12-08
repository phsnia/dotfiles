import QtQuick
import QtQuick.Layouts

import qs.Data as Dat
import qs.Generics as Gen

Rectangle {
  implicitWidth: dotContainer.implicitWidth + 10

  RowLayout {
    id: dotContainer

    anchors.centerIn: parent

    Item {
      implicitHeight: this.implicitWidth
      implicitWidth: 28

      Text {
        id: trashIcon

        property bool clearable: Dat.NotifServer.notifCount > 0

        anchors.centerIn: parent
        color: (clearable) ? Dat.Colors.current.on_surface : Dat.Colors.current.on_surface_variant
        font.family: Dat.Config.data.fontNerd
        font.pointSize: 12
        text: "󰆴"
      }

      Gen.MouseArea {
        layerColor: trashIcon.color
        layerRadius: parent.implicitWidth
        visible: trashIcon.clearable

        onClicked: Dat.NotifServer.clearNotifs()
      }
    }

    Rectangle {
      color: (!Dat.NotifServer.dndEnabled) ? Dat.Colors.current.secondary : "transparent"
      implicitHeight: 28
      implicitWidth: 28
      radius: 14

      Text {
        id: dndIcon

        anchors.centerIn: parent
        color: (!Dat.NotifServer.dndEnabled) ? Dat.Colors.current.on_secondary : Dat.Colors.current.on_surface
        font.family: Dat.Config.data.fontNerd
        font.pointSize: 12
        text: (!Dat.NotifServer.dndEnabled) ? "󰂚" : "󰂠"
      }

      Gen.MouseArea {
        layerColor: dndIcon.color
        layerRadius: 14

        onClicked: Dat.NotifServer.dndEnabled = !Dat.NotifServer.dndEnabled
      }
    }

    Rectangle {
      color: (Dat.SessionActions.idleInhibited) ? Dat.Colors.current.secondary : "transparent"
      implicitHeight: 28
      implicitWidth: 28
      radius: 14

      Text {
        id: idleIcon

        anchors.centerIn: parent
        color: (Dat.SessionActions.idleInhibited) ? Dat.Colors.current.on_secondary : Dat.Colors.current.on_surface
        font.family: Dat.Config.data.fontNerd
        font.pointSize: 12
        text: "󰅶"
      }

      Gen.MouseArea {
        layerColor: idleIcon.color
        layerRadius: 14

        onClicked: Dat.SessionActions.toggleIdle()
      }
    }
  }
}
