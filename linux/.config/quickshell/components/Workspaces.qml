import QtQuick
import QtQuick.Layouts
import Quickshell.I3

Row {
    Layout.fillHeight: true

    Repeater {
        model: I3.workspaces

        WorkspaceButton {
            required property var modelData
            name: modelData.name
            focused: modelData.focused
            urgent: modelData.urgent
            height: parent.height
            onClicked: modelData.activate()
        }
    }
}
