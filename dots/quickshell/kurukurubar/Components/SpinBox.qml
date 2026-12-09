import QtQuick
import QtQuick.Controls as Controls

import qs.Data as Dat
import qs.Generics as Gen
import qs.Components as Components

Controls.SpinBox {
  id: control

  font.family: Dat.Config.data.fontFamily
  font.pointSize: Components.ControlStyle.fontPointSize
  implicitHeight: Components.ControlStyle.controlHeight
  leftPadding: Components.ControlStyle.horizontalPadding
  palette.text: control.enabled ? Components.ControlStyle.text : Components.ControlStyle.disabledText
  rightPadding: 30
  editable: true

  background: Rectangle {
    color: control.enabled ? Components.ControlStyle.surface : Components.ControlStyle.disabledSurface
    border.color: !control.enabled
      ? Components.ControlStyle.outline
      : (control.visualFocus
        ? Components.ControlStyle.focus
        : Components.ControlStyle.outline)
    border.width: control.visualFocus ? 2 : 1
    radius: Components.ControlStyle.controlRadius
  }

  up.indicator: Gen.MatIcon {
    x: control.width - width - 4
    y: 1
    color: control.enabled ? Components.ControlStyle.text : Components.ControlStyle.disabledText
    font.pointSize: 13
    icon: "keyboard_arrow_up"
  }

  down.indicator: Gen.MatIcon {
    x: control.width - width - 4
    y: control.height - height - 1
    color: control.enabled ? Components.ControlStyle.text : Components.ControlStyle.disabledText
    font.pointSize: 13
    icon: "keyboard_arrow_down"
  }
}
