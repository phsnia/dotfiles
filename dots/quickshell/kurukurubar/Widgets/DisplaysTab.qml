import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import qs.Data as Dat

Rectangle {
  id: root

  color: Dat.Colors.current.surface_container_high
  radius: 20

  readonly property Item monitorDialogInputRegion: monitorConfiguration.monitorDialogInputRegion
  readonly property Item monitorDialogContentInputRegion: monitorConfiguration.monitorDialogContentInputRegion
  readonly property Item disableDialogInputRegion: monitorConfiguration.disableDialogInputRegion
  readonly property Item applyConfirmationInputRegion: monitorConfiguration.applyConfirmationInputRegion

  ScrollView {
    id: displayScroll

    anchors.fill: parent
    anchors.margins: 10
    clip: true
    contentWidth: availableWidth
    leftPadding: 10
    rightPadding: 10

    ColumnLayout {
      width: displayScroll.availableWidth
      spacing: 10

      Text {
        Layout.fillWidth: true
        color: Dat.Colors.current.on_surface
        font.pointSize: 16
        text: "Displays"
      }

      MonitorConfiguration {
        id: monitorConfiguration

        Layout.fillWidth: true
        dialogHostWidth: root.width
        dialogHostHeight: root.height
      }

      Rectangle {
        Layout.fillWidth: true
        color: Dat.Colors.current.outline
        implicitHeight: 1
      }

      DisplayControls {
        Layout.fillWidth: true
      }
    }
  }
}
