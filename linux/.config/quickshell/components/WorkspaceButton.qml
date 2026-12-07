import QtQuick
import QtQuick.Layouts
import "../Colors.js" as C

Rectangle {
    id: root

    required property string name
    required property bool focused
    required property bool urgent
    signal clicked()

    implicitWidth: label.implicitWidth + 10
    color: focused ? C.white : urgent ? C.red : "transparent"

    Text {
        id: label
        anchors.centerIn: parent
        text: root.name
        color: focused ? C.black : urgent ? C.black : C.fg
        font.family: "Comic Mono"
        font.pixelSize: 10
        font.bold: true
    }

    MouseArea {
        anchors.fill: parent
        onClicked: root.clicked()
    }
}
