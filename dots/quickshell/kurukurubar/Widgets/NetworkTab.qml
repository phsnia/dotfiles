import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell.Networking

import qs.Data as Dat
import qs.Generics as Gen

Item {
    id: root

    // ── state machine ──
    // IDLE:       list only, no panel
    // DETAIL:     viewing a connected/known network (disconnect/forget)
    // INPUT:      entering password for unknown network
    // CONNECTING: waiting for connection result
    // ERROR:      connection failed, can retry
    state: "IDLE"

    property var selectedNetwork: null
    property string errorMsg: ""
    property var ctxNetwork: null
    property point ctxPos: Qt.point(0, 0)

    function goIdle() {
        selectedNetwork = null
        errorMsg = ""
        pskInput.text = ""
        state = "IDLE"
    }

    function selectConnected(net) {
        selectedNetwork = net
        errorMsg = ""
        pskInput.text = ""
        state = "DETAIL"
    }

    function selectNew(net) {
        selectedNetwork = net
        errorMsg = ""
        pskInput.text = ""
        state = "INPUT"
        pskInput.forceActiveFocus()
    }

    function tryConnect() {
        if (!selectedNetwork) return
        var net = selectedNetwork
        errorMsg = ""

        if (pskInput.text.length > 0) {
            net.connectWithPsk(pskInput.text)
        } else if (net.known) {
            net.connect()
        } else if (net.security === WifiSecurityType.Open) {
            net.connect()
        } else {
            errorMsg = "Password required"
            state = "ERROR"
            return
        }
        state = "CONNECTING"
    }

    function onFailed() {
        errorMsg = "Connection failed"
        state = "ERROR"
    }

    function doDisconnect() {
        if (selectedNetwork) selectedNetwork.disconnect()
        goIdle()
    }

    function doForget() {
        if (selectedNetwork) selectedNetwork.forget()
        goIdle()
    }

    states: [
        State {
            name: "IDLE"
            PropertyChanges { target: detailPanel; visible: false }
        },
        State {
            name: "DETAIL"
            PropertyChanges { target: detailPanel; visible: true }
            PropertyChanges { target: pskRow; visible: false }
            PropertyChanges { target: connectBtn; visible: false }
            PropertyChanges { target: dcBtn; visible: true }
            PropertyChanges { target: statusText; text: "Connected" }
            PropertyChanges { target: statusText; visible: root.selectedNetwork && root.selectedNetwork.connected }
        },
        State {
            name: "INPUT"
            PropertyChanges { target: detailPanel; visible: true }
            PropertyChanges { target: pskRow; visible: true }
            PropertyChanges { target: connectBtn; visible: true }
            PropertyChanges { target: dcBtn; visible: false }
            PropertyChanges { target: statusText; visible: false }
        },
        State {
            name: "CONNECTING"
            PropertyChanges { target: detailPanel; visible: true }
            PropertyChanges { target: pskRow; visible: false }
            PropertyChanges { target: connectBtn; visible: false }
            PropertyChanges { target: dcBtn; visible: false }
            PropertyChanges { target: statusText; text: "Connecting..."; visible: true }
        },
        State {
            name: "ERROR"
            PropertyChanges { target: detailPanel; visible: true }
            PropertyChanges { target: pskRow; visible: true }
            PropertyChanges { target: connectBtn; visible: true }
            PropertyChanges { target: dcBtn; visible: false }
            PropertyChanges { target: statusText; visible: false }
        }
    ]

    readonly property var wifiDevice: Dat.Network.wifiDevice

    onWifiDeviceChanged: {
        if (wifiDevice) wifiDevice.scannerEnabled = true
    }

    function wiredAction() {
        const dev = Dat.Network.wiredDevice
        if (!dev) return
        if (Dat.Network.wiredConnected) {
            dev.disconnect()
        } else {
            Dat.Network.wiredNetwork?.connect()
        }
    }

    ScrollView {
        id: scroll
        anchors.fill: parent
        anchors.margins: 10
        clip: true
        contentWidth: availableWidth

        ColumnLayout {
            width: scroll.availableWidth
            spacing: 6

            // ── Ethernet card ──
            Rectangle {
                visible: Dat.Network.wiredDevice !== null
                Layout.fillWidth: true
                height: ethRow.height + 16
                radius: 8
                color: Dat.Colors.current.surface_container_high

                RowLayout {
                    id: ethRow
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.margins: 8
                    spacing: 8

                    Gen.MatIcon {
                        icon: Dat.Network.wiredLink ? "settings_ethernet" : "cable"
                        color: Dat.Network.wiredLink ? Dat.Colors.current.primary : Dat.Colors.current.on_surface_variant
                        font.pointSize: 16
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0

                        Text {
                            text: Dat.Network.wiredConnected && Dat.Network.wiredNetwork?.name
                                ? Dat.Network.wiredNetwork.name : "Ethernet"
                            color: Dat.Colors.current.on_surface
                            font.pointSize: 10
                            font.bold: true
                            font.family: Dat.Config.data.fontFamily
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }

                        Text {
                            text: Dat.Network.detail + (Dat.Network.wiredSpeedLabel !== "" ? " · " + Dat.Network.wiredSpeedLabel : "")
                            color: Dat.Colors.current.on_surface_variant
                            font.pointSize: 8
                            font.family: Dat.Config.data.fontFamily
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }
                    }

                    Text {
                        visible: Dat.Network.wiredLink
                        text: Dat.Network.wiredConnected ? "Disconnect" : "Connect"
                        color: Dat.Network.wiredConnected ? Dat.Colors.current.error : Dat.Colors.current.primary
                        font.pointSize: 9
                        font.family: Dat.Config.data.fontFamily

                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -4
                            onClicked: root.wiredAction()
                        }
                    }
                }
            }

            // ── Wi-Fi toggle ──
            RowLayout {
                Layout.fillWidth: true

                Gen.MatIcon {
                    icon: Networking.wifiEnabled ? "wifi" : "wifi_off"
                    color: Dat.Colors.current.primary
                    font.pointSize: 16
                }

                Text {
                    text: "Wi-Fi"
                    color: Dat.Colors.current.on_surface
                    font.pointSize: 12
                    font.bold: true
                    font.family: Dat.Config.data.fontFamily
                    Layout.fillWidth: true
                }

                Rectangle {
                    width: 40; height: 20; radius: 10
                    color: Networking.wifiEnabled ? Dat.Colors.current.primary : Dat.Colors.current.surface_container_high

                    Rectangle {
                        width: 16; height: 16; radius: 8
                        color: Dat.Colors.current.on_primary
                        anchors.verticalCenter: parent.verticalCenter
                        x: Networking.wifiEnabled ? parent.width - width - 2 : 2
                        Behavior on x { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                    }

                    MouseArea {
                        anchors.fill: parent
                        onClicked: Networking.wifiEnabled = !Networking.wifiEnabled
                    }
                }
            }

            Rectangle { Layout.fillWidth: true; height: 1; color: Dat.Colors.current.outline_variant }

            // ── Detail/Input panel ──
            Rectangle {
                id: detailPanel
                Layout.fillWidth: true
                height: detailCol.height + 16
                radius: 8
                color: Dat.Colors.current.surface_container_high

                ColumnLayout {
                    id: detailCol
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 8
                    spacing: 6

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        Gen.MatIcon {
                            icon: root.selectedNetwork && root.selectedNetwork.connected ? "wifi" : "wifi_find"
                            color: Dat.Colors.current.primary
                            font.pointSize: 14
                        }

                        Text {
                            text: root.selectedNetwork ? root.selectedNetwork.name : ""
                            color: Dat.Colors.current.on_surface
                            font.pointSize: 10
                            font.bold: true
                            font.family: Dat.Config.data.fontFamily
                            Layout.fillWidth: true
                        }

                        Gen.MatIcon {
                            icon: "close"
                            color: Dat.Colors.current.on_surface_variant
                            font.pointSize: 14
                            MouseArea { anchors.fill: parent; onClicked: root.goIdle() }
                        }
                    }

                    Text {
                        id: statusText
                        color: Dat.Colors.current.primary
                        font.pointSize: 9
                        font.family: Dat.Config.data.fontFamily
                    }

                    Text {
                        visible: root.selectedNetwork !== null
                        text: root.selectedNetwork ? "Signal: " + Math.round(root.selectedNetwork.signalStrength * 100) + "%" : ""
                        color: Dat.Colors.current.on_surface_variant
                        font.pointSize: 8
                        font.family: Dat.Config.data.fontFamily
                    }

                    // password row
                    Rectangle {
                        id: pskRow
                        Layout.fillWidth: true
                        height: 28; radius: 6
                        color: Dat.Colors.current.surface_container
                        border.color: pskInput.activeFocus ? Dat.Colors.current.primary : Dat.Colors.current.outline_variant
                        border.width: pskInput.activeFocus ? 2 : 1

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 8; anchors.rightMargin: 4
                            spacing: 4

                            TextInput {
                                id: pskInput
                                Layout.fillWidth: true; Layout.fillHeight: true
                                verticalAlignment: Text.AlignVCenter
                                color: Dat.Colors.current.on_surface
                                font.pointSize: 10
                                font.family: Dat.Config.data.fontFamily
                                echoMode: showPsk.checked ? TextInput.Normal : TextInput.Password
                                clip: true

                                Text {
                                    anchors.fill: parent
                                    verticalAlignment: Text.AlignVCenter
                                    text: "Password"
                                    color: Dat.Colors.current.on_surface_variant
                                    font.pointSize: 10
                                    font.family: Dat.Config.data.fontFamily
                                    visible: !pskInput.text && !pskInput.activeFocus
                                }

                                Keys.onReturnPressed: root.tryConnect()
                            }

                            Gen.MatIcon {
                                id: showPsk
                                property bool checked: false
                                icon: checked ? "visibility" : "visibility_off"
                                color: Dat.Colors.current.on_surface_variant
                                font.pointSize: 14
                                MouseArea { anchors.fill: parent; onClicked: showPsk.checked = !showPsk.checked }
                            }
                        }
                    }

                    Text {
                        visible: root.errorMsg !== ""
                        text: root.errorMsg
                        color: Dat.Colors.current.error
                        font.pointSize: 8
                        font.family: Dat.Config.data.fontFamily
                    }

                    // action buttons
                    RowLayout {
                        spacing: 6

                        Rectangle {
                            id: connectBtn
                            width: connectText.width + 16; height: 24; radius: 6
                            color: Dat.Colors.current.primary

                            Text {
                                id: connectText; anchors.centerIn: parent
                                text: "Connect"
                                color: Dat.Colors.current.on_primary
                                font.pointSize: 9; font.family: Dat.Config.data.fontFamily
                            }
                            MouseArea { anchors.fill: parent; onClicked: root.tryConnect() }
                        }

                        Rectangle {
                            id: dcBtn
                            width: dcText.width + 16; height: 24; radius: 6
                            color: Dat.Colors.current.error

                            Text {
                                id: dcText; anchors.centerIn: parent
                                text: "Disconnect"
                                color: Dat.Colors.current.on_error
                                font.pointSize: 9; font.family: Dat.Config.data.fontFamily
                            }
                            MouseArea { anchors.fill: parent; onClicked: root.doDisconnect() }
                        }

                        Rectangle {
                            visible: root.selectedNetwork && root.selectedNetwork.known
                            width: forgetText.width + 16; height: 24; radius: 6
                            color: "transparent"
                            border.color: Dat.Colors.current.error; border.width: 1

                            Text {
                                id: forgetText; anchors.centerIn: parent
                                text: "Forget"
                                color: Dat.Colors.current.error
                                font.pointSize: 9; font.family: Dat.Config.data.fontFamily
                            }
                            MouseArea { anchors.fill: parent; onClicked: root.doForget() }
                        }
                    }
                }
            }

            // ── Network list ──
            ColumnLayout {
                id: netCol
                Layout.fillWidth: true
                spacing: 2
                visible: Networking.wifiEnabled && root.wifiDevice

                Repeater {
                    model: root.wifiDevice ? root.wifiDevice.networks : []

                    Rectangle {
                        required property var modelData
                        Layout.fillWidth: true
                        height: 36; radius: 8
                        color: modelData.connected ? Dat.Colors.current.primary_container
                             : (root.selectedNetwork === modelData) ? Dat.Colors.current.surface_container_high
                             : "transparent"

                        Connections {
                            target: modelData
                            function onConnectionFailed() {
                                if (root.selectedNetwork === modelData) root.onFailed()
                            }
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 8; anchors.rightMargin: 8
                            spacing: 8

                            Gen.MatIcon {
                                icon: {
                                    if (modelData.stateChanging) return "sync"
                                    var s = modelData.signalStrength
                                    if (s > 0.75) return "signal_wifi_4_bar"
                                    if (s > 0.50) return "network_wifi_3_bar"
                                    if (s > 0.25) return "network_wifi_2_bar"
                                    return "network_wifi_1_bar"
                                }
                                color: modelData.connected ? Dat.Colors.current.on_primary_container : Dat.Colors.current.on_surface
                                font.pointSize: 14
                            }

                            ColumnLayout {
                                Layout.fillWidth: true; spacing: 0

                                Text {
                                    text: modelData.name
                                    color: modelData.connected ? Dat.Colors.current.on_primary_container : Dat.Colors.current.on_surface
                                    font.pointSize: 10; font.bold: modelData.connected
                                    font.family: Dat.Config.data.fontFamily
                                    elide: Text.ElideRight; Layout.fillWidth: true
                                }

                                Text {
                                    visible: modelData.connected
                                    text: "Connected"
                                    color: Dat.Colors.current.on_primary_container
                                    font.pointSize: 8; font.family: Dat.Config.data.fontFamily; opacity: 0.7
                                }

                                Text {
                                    visible: modelData.stateChanging
                                    text: "Connecting..."
                                    color: Dat.Colors.current.on_surface_variant
                                    font.pointSize: 8; font.family: Dat.Config.data.fontFamily; opacity: 0.7
                                }
                            }

                            Gen.MatIcon {
                                visible: modelData.known && !modelData.connected
                                icon: "bookmark"
                                color: Dat.Colors.current.on_surface_variant; font.pointSize: 12
                            }

                            Gen.MatIcon {
                                visible: modelData.security !== WifiSecurityType.Open
                                icon: "lock"
                                color: modelData.connected ? Dat.Colors.current.on_primary_container : Dat.Colors.current.on_surface_variant
                                font.pointSize: 12
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            onClicked: mouse => {
                                if (mouse.button === Qt.RightButton) {
                                    if (!modelData.known) return
                                    var p = mapToItem(root, mouse.x, mouse.y)
                                    root.ctxNetwork = modelData
                                    root.ctxPos = Qt.point(p.x, p.y)
                                    return
                                }
                                root.ctxNetwork = null

                                if (modelData.connected) {
                                    root.selectConnected(modelData)
                                } else if (modelData.known) {
                                    modelData.connect()
                                } else {
                                    root.selectNew(modelData)
                                }
                            }
                        }
                    }
                }
            }

            Text {
                visible: !Networking.wifiEnabled
                text: "Wi-Fi is disabled"
                color: Dat.Colors.current.on_surface_variant
                font.pointSize: 10; font.family: Dat.Config.data.fontFamily
                Layout.fillWidth: true; Layout.preferredHeight: 60
                horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
            }
        }
    }

    // ── Context menu overlay ──
    MouseArea {
        anchors.fill: parent
        visible: root.ctxNetwork !== null; z: 100
        onClicked: root.ctxNetwork = null
    }

    Rectangle {
        id: ctxMenu
        visible: root.ctxNetwork !== null; z: 101
        x: Math.min(root.ctxPos.x, Math.max(0, root.width - width))
        y: Math.min(root.ctxPos.y, Math.max(0, root.height - height))
        width: ctxLabel.width + 20; height: 28; radius: 8
        color: Dat.Colors.current.surface_container_high
        border.color: Dat.Colors.current.outline_variant; border.width: 1

        Text {
            id: ctxLabel; anchors.centerIn: parent
            color: Dat.Colors.current.error
            font.family: Dat.Config.data.fontFamily; font.pointSize: 9
            text: "Forget this network"
        }

        MouseArea {
            anchors.fill: parent
            onClicked: {
                if (root.ctxNetwork) root.ctxNetwork.forget()
                if (root.selectedNetwork === root.ctxNetwork) root.goIdle()
                root.ctxNetwork = null
            }
        }
    }
}
