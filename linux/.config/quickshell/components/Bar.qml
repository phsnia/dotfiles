import Quickshell
import QtQuick
import QtQuick.Layouts
import "../Colors.js" as C

PanelWindow {
    anchors {
        top: true
        left: true
        right: true
    }
    implicitHeight: 26
    color: C.bg_dark

    RowLayout {
        anchors.fill: parent
        spacing: 0

        Workspaces {}

        Item { Layout.fillWidth: true }

        Battery {}
        Separator {}
        Volume {}
        Separator {}
        Clock {}
    }

    Rectangle {
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        height: 1
        color: C.border
    }
}
