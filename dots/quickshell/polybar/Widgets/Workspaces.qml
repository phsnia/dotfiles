import QtQuick
import qs.Data as Dat
import qs.Generics as Gen

Row {
  spacing: 0
  height: Dat.Theme.barHeight

  Repeater {
    model: Dat.Wm.workspaces
    Gen.BarText {
      required property var modelData
      font.pointSize: Dat.Theme.textSize + 1
      topPadding: 4
      text: "[" + modelData.name + "]"
      color: modelData.focused ? Dat.Theme.active
           : modelData.urgent ? Dat.Theme.urgent
           : modelData.active ? Dat.Theme.occupied : Dat.Theme.empty
      MouseArea {
        anchors.fill: parent
        onClicked: Dat.Wm.goTo(modelData)
      }
    }
  }
}
