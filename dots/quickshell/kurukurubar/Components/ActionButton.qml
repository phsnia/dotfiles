import QtQuick
import QtQuick.Controls as Controls

import qs.Data as Dat
import qs.Components as Components

Controls.Button {
  id: control

  font.family: Dat.Config.data.fontFamily
  font.pointSize: Components.ControlStyle.fontPointSize
  implicitHeight: Components.ControlStyle.controlHeight
  horizontalPadding: Components.ControlStyle.horizontalPadding

  background: Rectangle {
    color: !control.enabled
      ? Components.ControlStyle.disabledSurface
      : (control.down
        ? Components.ControlStyle.pressedSurface
        : (control.hovered ? Components.ControlStyle.selectedSurface : Components.ControlStyle.surface))
    radius: Components.ControlStyle.controlRadius
  }

  contentItem: Text {
    color: control.enabled
      ? (control.hovered ? Components.ControlStyle.selectedText : Components.ControlStyle.text)
      : Components.ControlStyle.disabledText
    elide: Text.ElideRight
    font: control.font
    horizontalAlignment: Text.AlignHCenter
    text: control.text
    verticalAlignment: Text.AlignVCenter
  }
}
