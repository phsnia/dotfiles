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

    readonly property var wifiDevice: {
        if (!Networking.devices) return null
        var vals = Networking.devices.values
        if (!vals) return null
        for (var i = 0; i < vals.length; i++) {
            if (vals[i].type === DeviceType.Wifi) return vals[i]
        }
        return null
    }

    readonly property var activeNetwork: {
        if (!wifiDevice || !wifiDevice.networks) return null
        var nets = wifiDevice.networks.values
        if (!nets) return null
        for (var i = 0; i < nets.length; i++) {
            if (nets[i].connected) return nets[i]
        }
        return null
    }

    readonly property string icon: {
        if (!Networking.wifiEnabled) return "wifi_off"
        if (!activeNetwork) return "signal_wifi_off"
        var s = activeNetwork.signalStrength
        if (s > 0.75) return "signal_wifi_4_bar"
        if (s > 0.50) return "network_wifi_3_bar"
        if (s > 0.25) return "network_wifi_2_bar"
        return "network_wifi_1_bar"
    }

    RowLayout {
        id: netRow
        anchors.verticalCenter: parent.verticalCenter
        anchors.left: parent.left
        anchors.leftMargin: 6
        spacing: 4

        Gen.MatIcon {
            icon: root.icon
            color: Dat.Colors.current.tertiary
            font.pointSize: 11
        }

        Text {
            visible: root.activeNetwork != null
            text: root.activeNetwork?.name ?? ""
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
            if (mouse.button === Qt.RightButton) {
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
