import QtQuick
import QtQuick.Controls as Controls

import qs.Data as Dat
import qs.Generics as Gen
import qs.Components as Components

Controls.ComboBox {
  id: control

  font.family: Dat.Config.data.fontFamily
  font.pointSize: Components.ControlStyle.fontPointSize
  implicitHeight: Components.ControlStyle.controlHeight
  leftPadding: Components.ControlStyle.horizontalPadding
  rightPadding: 30

  background: Rectangle {
    color: control.enabled ? Components.ControlStyle.surface : Components.ControlStyle.disabledSurface
    border.color: !control.enabled
      ? Components.ControlStyle.outline
      : (control.visualFocus || control.down
        ? Components.ControlStyle.focus
        : Components.ControlStyle.outline)
    border.width: control.visualFocus ? 2 : 1
    radius: Components.ControlStyle.controlRadius
  }

  contentItem: Text {
    color: control.enabled ? Components.ControlStyle.text : Components.ControlStyle.disabledText
    elide: Text.ElideRight
    font: control.font
    text: control.currentIndex >= 0 && control.currentIndex < control.count
      ? control.textAt(control.currentIndex)
      : ""
    verticalAlignment: Text.AlignVCenter
  }

  delegate: Controls.ItemDelegate {
    id: optionDelegate

    required property int index

    width: control.width
    height: Components.ControlStyle.controlHeight
    highlighted: control.highlightedIndex === index

    background: Rectangle {
      color: optionDelegate.highlighted ? Components.ControlStyle.selectedSurface : Components.ControlStyle.surface
      radius: Components.ControlStyle.controlRadius
    }

    contentItem: Text {
      color: optionDelegate.highlighted ? Components.ControlStyle.selectedText : Components.ControlStyle.text
      elide: Text.ElideRight
      font.family: Dat.Config.data.fontFamily
      font.pointSize: Components.ControlStyle.fontPointSize
      text: control.textAt(optionDelegate.index)
      verticalAlignment: Text.AlignVCenter
    }
  }

  indicator: Gen.MatIcon {
    anchors.right: parent.right
    anchors.rightMargin: 6
    anchors.verticalCenter: parent.verticalCenter
    color: control.enabled ? Components.ControlStyle.text : Components.ControlStyle.disabledText
    font.pointSize: 16
    icon: control.popup.visible ? "arrow_drop_up" : "arrow_drop_down"
  }

  popup: Controls.Popup {
    y: control.height - 1
    width: control.width
    implicitHeight: Math.min(contentItem.implicitHeight, 240)
    padding: 2

    background: Rectangle {
      color: Components.ControlStyle.surface
      border.color: Components.ControlStyle.outline
      border.width: 1
      radius: Components.ControlStyle.controlRadius
    }

    contentItem: ListView {
      clip: true
      implicitHeight: contentHeight
      model: control.popup.visible ? control.delegateModel : null
      currentIndex: control.highlightedIndex
    }
  }
}
