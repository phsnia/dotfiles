import QtQuick
import QtQuick.Layouts

import qs.Components as Components
import qs.Data as Dat

// Draft-state form for the selected output; the controller owns the draft fields.
ColumnLayout {
  id: root

  property var controller: null

  signal applyRequested()

  Layout.fillWidth: true
  spacing: 10

  RowLayout {
    Layout.fillWidth: true
    spacing: 20

    GridLayout {
      Layout.fillWidth: true
      columnSpacing: 8
      columns: 2
      rowSpacing: 8

      Text {
        Layout.preferredWidth: 86
        color: Dat.Colors.current.on_surface
        text: "Display"
      }

      Components.ComboBox {
        Layout.fillWidth: true
        currentIndex: Dat.Displays.outputs.findIndex(output => output.name === Dat.Displays.selectedOutputName)
        model: root.controller.outputChoices
        textRole: "label"
        enabled: count > 0
        onActivated: index => Dat.Displays.selectOutput(root.controller.outputChoices[index].name)
      }

      Text {
        Layout.preferredWidth: 86
        color: Dat.Colors.current.on_surface
        text: "Enabled"
      }

      Components.Switch {
        Layout.alignment: Qt.AlignLeft
        checked: root.controller.draftEnabled
        enabled: root.controller.selectedOutput !== null
        onClicked: root.controller.draftEnabled = checked
      }

      Text {
        Layout.preferredWidth: 86
        color: Dat.Colors.current.on_surface
        text: "Resolution"
      }

      Components.ComboBox {
        Layout.fillWidth: true
        currentIndex: root.controller.resolutionChoices.indexOf(root.controller.draftResolution)
        model: root.controller.resolutionChoices
        enabled: root.controller.selectedOutput !== null && count > 0
        onActivated: index => root.controller.selectResolution(root.controller.resolutionChoices[index])
      }

      Text {
        Layout.preferredWidth: 86
        color: Dat.Colors.current.on_surface
        text: "Refresh rate"
      }

      Components.ComboBox {
        Layout.fillWidth: true
        currentIndex: {
          const matchingIndex = root.controller.refreshChoices.findIndex(choice => choice.value === root.controller.draftRefreshRate);
          return matchingIndex >= 0 ? matchingIndex : (root.controller.refreshChoices.length > 0 ? 0 : -1);
        }
        model: root.controller.refreshChoices.map(choice => choice.label)
        enabled: root.controller.selectedOutput !== null && count > 0
        onActivated: index => root.controller.draftRefreshRate = root.controller.refreshChoices[index].value
      }
    }

    GridLayout {
      Layout.fillWidth: true
      columnSpacing: 8
      columns: 2
      rowSpacing: 8

      Text {
        Layout.preferredWidth: 86
        color: Dat.Colors.current.on_surface
        text: "Scale"
      }

      Components.ComboBox {
        Layout.fillWidth: true
        currentIndex: root.controller.scaleChoices.findIndex(choice => choice.value === root.controller.draftScale)
        model: root.controller.scaleChoices
        textRole: "label"
        enabled: root.controller.selectedOutput !== null
        onActivated: index => root.controller.draftScale = root.controller.scaleChoices[index].value
      }

      Text {
        Layout.preferredWidth: 86
        color: Dat.Colors.current.on_surface
        text: "Rotation"
      }

      Components.ComboBox {
        Layout.fillWidth: true
        currentIndex: root.controller.rotationChoices.findIndex(choice => choice.value === root.controller.draftRotation)
        model: root.controller.rotationChoices
        textRole: "label"
        enabled: root.controller.selectedOutput !== null
        onActivated: index => root.controller.draftRotation = root.controller.rotationChoices[index].value
      }

      Text {
        Layout.preferredWidth: 86
        color: Dat.Colors.current.on_surface
        text: "Reflection"
      }

      Components.ComboBox {
        Layout.fillWidth: true
        currentIndex: root.controller.reflectionChoices.findIndex(choice => choice.value === root.controller.draftReflected)
        model: root.controller.reflectionChoices
        textRole: "label"
        enabled: root.controller.selectedOutput !== null
        onActivated: index => root.controller.draftReflected = root.controller.reflectionChoices[index].value
      }

      Text {
        Layout.preferredWidth: 86
        color: Dat.Colors.current.on_surface
        text: "Position"
      }

      RowLayout {
        Layout.fillWidth: true
        spacing: 6

        Text {
          color: Dat.Colors.current.on_surface
          text: "X"
        }

        Components.SpinBox {
          Layout.fillWidth: true
          from: -16384
          to: 16384
          value: root.controller.draftX
          enabled: root.controller.selectedOutput !== null
          onValueModified: root.controller.setDraftPosition(Dat.Displays.selectedOutputName, value, root.controller.draftY)
        }

        Text {
          color: Dat.Colors.current.on_surface
          text: "Y"
        }

        Components.SpinBox {
          Layout.fillWidth: true
          from: -16384
          to: 16384
          value: root.controller.draftY
          enabled: root.controller.selectedOutput !== null
          onValueModified: root.controller.setDraftPosition(Dat.Displays.selectedOutputName, root.controller.draftX, value)
        }
      }
    }
  }

  RowLayout {
    Layout.fillWidth: true

    Text {
      Layout.fillWidth: true
      color: Dat.Colors.current.on_surface_variant
      elide: Text.ElideRight
      text: !root.controller.selectedOutput
        ? "Select a display to configure it."
        : root.controller.refreshChoices.length === 0
          ? "No supported refresh rate is available for this resolution."
          : !root.controller.draftEnabled && root.controller.selectedOutput.active
            ? (root.controller.activeOutputCount <= 1
              ? "At least one display must remain enabled."
              : "Disabling an output may move its workspace and windows.")
            : "Changes apply to this Sway session only. Primary-display and mirroring controls are unavailable."
      font.pointSize: 9
    }

    Components.ActionButton {
      text: Dat.Displays.applying ? "Applying…" : "Apply"
      enabled: root.controller.selectedOutput !== null
        && root.controller.draftResolution.length > 0
        && root.controller.refreshChoices.length > 0
        && (root.controller.draftEnabled || !root.controller.selectedOutput.active || root.controller.activeOutputCount > 1)
        && !Dat.Displays.applying

      onClicked: root.applyRequested()
    }
  }
}
