import QtQuick
import QtQuick.Layouts

import qs.Data as Dat
import qs.Containers as Con

Rectangle {
  id: root

  readonly property Item monitorDialogInputRegion: centralSwipable.monitorDialogInputRegion
  readonly property Item monitorDialogContentInputRegion: centralSwipable.monitorDialogContentInputRegion
  readonly property Item disableDialogInputRegion: centralSwipable.disableDialogInputRegion
  readonly property Item applyConfirmationInputRegion: centralSwipable.applyConfirmationInputRegion

  color: Dat.Colors.withAlpha(Dat.Colors.current.surface, 0.9)
  radius: 20

  RowLayout {
    anchors.fill: parent
    spacing: 0

    Con.CentralSwipable {
      id: centralSwipable

      Layout.fillHeight: true
      Layout.fillWidth: true
    }

    KuruKuru {
      Layout.fillHeight: true
      Layout.fillWidth: true
    }
  }
}
