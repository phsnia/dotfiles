import QtQuick
import QtQuick.Layouts
import Quickshell.Networking

import qs.Data as Dat
import qs.Generics as Gen

Rectangle {
    id: root

    color: Dat.Colors.current.surface_container_high
    implicitWidth: netRow.width + 12
    height: 20
    radius: 20

    Behavior on implicitWidth {
        NumberAnimation {
            duration: Dat.MaterialEasing.standardDecelTime
            easing.bezierCurve: Dat.MaterialEasing.standardDecel
        }
    }

    RowLayout {
        id: netRow
        anchors.verticalCenter: parent.verticalCenter
        anchors.left: parent.left
        anchors.leftMargin: 6
        spacing: 4

        Gen.MatIcon {
            icon: Dat.Network.icon
            color: Dat.Colors.current.tertiary
            font.pointSize: 11
        }

        Text {
            visible: Dat.Network.label !== ""
            text: Dat.Network.label
            color: Dat.Colors.current.on_surface
            font.pointSize: 10
            font.family: Dat.Config.data.fontFamily
            Layout.maximumWidth: 80
            elide: Text.ElideRight
        }
    }

    Gen.MouseArea {
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        layerColor: Dat.Colors.current.tertiary
        layerRadius: 20

        onClicked: mouse => {
            // Left-click toggles Wi-Fi, unless a cable is in use — then open the tab
            // so Wi-Fi isn't turned off while Ethernet is the active link.
            if (mouse.button === Qt.RightButton || Dat.Network.wiredLink) {
                if (Dat.Globals.notchState === "FULLY_EXPANDED" && Dat.Globals.swipeIndex === 4 && Dat.Globals.settingsTabIndex === 2) {
                    Dat.Globals.notchState = "EXPANDED"
                } else {
                    Dat.Globals.notchState = "FULLY_EXPANDED"
                    Dat.Globals.swipeIndex = 4
                    Dat.Globals.settingsTabIndex = 2
                }
            } else {
                Networking.wifiEnabled = !Networking.wifiEnabled
            }
        }
    }
}
