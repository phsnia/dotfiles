import QtQuick
import QtQuick.Controls as Controls

import qs.Data as Dat
import qs.Components as Components

Controls.Switch {
  id: control

  font.family: Dat.Config.data.fontFamily
  font.pointSize: Components.ControlStyle.fontPointSize
  implicitHeight: Components.ControlStyle.controlHeight
  implicitWidth: 42
  padding: 0

  indicator: Rectangle {
    x: control.mirrored ? 0 : control.width - width
    y: (control.height - height) / 2
    implicitWidth: 42
    implicitHeight: 24
    color: control.checked ? Components.ControlStyle.focus : Components.ControlStyle.surface
    border.color: control.visualFocus ? Components.ControlStyle.focus : Components.ControlStyle.outline
    border.width: control.visualFocus ? 2 : 1
    radius: height / 2

    Rectangle {
      x: 2 + control.visualPosition * (parent.width - width - 4)
      y: 2
      width: 18
      height: 18
      color: control.checked ? Components.ControlStyle.selectedText : Components.ControlStyle.outline
      radius: height / 2

      Behavior on x {
        NumberAnimation {
          duration: Dat.MaterialEasing.standardTime
          easing.bezierCurve: Dat.MaterialEasing.standard
        }
      }
    }
  }
}
