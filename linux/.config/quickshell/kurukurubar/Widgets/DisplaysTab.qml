import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import qs.Components as Components
import qs.Data as Dat
import qs.Generics as Gen

Rectangle {
  id: root

  color: Dat.Colors.current.surface_container_high
  radius: 20

  property var selectedOutput: Dat.Displays.selectedOutput
  property string draftResolution: ""
  property int draftRefreshRate: 0
  property real draftScale: 1
  property int draftX: 0
  property int draftY: 0
  property int draftRotation: 0
  property bool draftReflected: false
  property bool draftEnabled: true
  property var draftPositions: ({})
  property var frozenDiagramBounds: null
  readonly property int activeOutputCount: Dat.Displays.outputs.filter(output => output.active).length
  readonly property Item monitorDialogInputRegion: monitorDialogBackground
  readonly property Item monitorDialogContentInputRegion: monitorDialogScroll
  readonly property Item disableDialogInputRegion: disableDialogBackground

  readonly property var outputChoices: Dat.Displays.outputs.map((output, index) => {
    const model = [output.make, output.model].filter(value => value).join(" ");
    return {
      name: output.name,
      label: `${index + 1} - ${model || output.name}`
    };
  })
  readonly property var resolutionChoices: {
    const output = root.selectedOutput;
    if (!output) {
      return [];
    }

    const resolutions = {};
    for (const mode of output.modes || []) {
      resolutions[`${mode.width}x${mode.height}`] = true;
    }
    return Object.keys(resolutions).sort((a, b) => {
      const [aWidth, aHeight] = a.split("x").map(Number);
      const [bWidth, bHeight] = b.split("x").map(Number);
      return (aWidth * aHeight) - (bWidth * bHeight);
    });
  }
  readonly property var refreshChoices: {
    const output = root.selectedOutput;
    const [width, height] = root.draftResolution.split("x").map(Number);
    if (!output || !Number.isFinite(width) || !Number.isFinite(height)) {
      return [];
    }

    const refreshRates = {};
    for (const mode of output.modes || []) {
      const refresh = Number(mode.refresh);
      if (Number(mode.width) === width && Number(mode.height) === height && Number.isFinite(refresh) && refresh > 0) {
        refreshRates[refresh] = true;
      }
    }
    const currentMode = output.current_mode;
    const currentRefresh = Number(currentMode?.refresh);
    if (currentMode
      && Number(currentMode.width) === width
      && Number(currentMode.height) === height
      && Number.isFinite(currentRefresh)
      && currentRefresh > 0) {
      refreshRates[currentRefresh] = true;
    }
    return Object.keys(refreshRates)
      .map(Number)
      .sort((a, b) => a - b)
      .map(value => ({
        value,
        label: `${Number((value / 1000).toFixed(3))} Hz`
      }));
  }
  readonly property var scaleChoices: {
    const values = [0.5, 0.75, 1, 1.25, 1.5, 1.75, 2, 2.5, 3];
    if (root.draftScale > 0 && !values.includes(root.draftScale)) {
      values.push(root.draftScale);
    }
    return values.sort((a, b) => a - b).map(value => ({
      value,
      label: `${value}x`
    }));
  }
  readonly property var rotationChoices: [
    { value: 0, label: "None" },
    { value: 90, label: "90°" },
    { value: 180, label: "180°" },
    { value: 270, label: "270°" }
  ]
  readonly property var reflectionChoices: [
    { value: false, label: "None" },
    { value: true, label: "Horizontal" }
  ]
  readonly property var monitorLayout: root.createMonitorLayout()

  Component.onCompleted: root.syncDraftPositions()

  function createMonitorLayout(): var {
    const outputs = Dat.Displays.outputs;
    const active = outputs.filter(output => output.active && output.rect && output.rect.width > 0 && output.rect.height > 0);
    const cards = [];
    let left = active.length ? Infinity : 0;
    let top = active.length ? Infinity : 0;
    let right = active.length ? -Infinity : 0;
    let bottom = active.length ? -Infinity : 0;

    for (const output of active) {
      const rect = output.rect;
      const position = root.draftPositions[output.name] || { x: rect.x, y: rect.y };
      cards.push({
        output,
        x: position.x,
        y: position.y,
        width: rect.width,
        height: rect.height
      });
      left = Math.min(left, position.x);
      top = Math.min(top, position.y);
      right = Math.max(right, position.x + rect.width);
      bottom = Math.max(bottom, position.y + rect.height);
    }

    let nextX = active.length ? right + 40 : 0;
    for (const output of outputs.filter(candidate => !candidate.active)) {
      const mode = output.current_mode || output.modes?.[0];
      const scale = output.scale || 1;
      const width = mode ? mode.width / scale : 1600;
      const height = mode ? mode.height / scale : 900;
      cards.push({ output, x: nextX, y: top, width, height });
      nextX += width + 40;
      right = Math.max(right, nextX - 40);
      bottom = Math.max(bottom, top + height);
    }

    const bounds = root.frozenDiagramBounds;
    return {
      cards,
      left: bounds?.left ?? left,
      top: bounds?.top ?? top,
      width: bounds?.width ?? Math.max(1, right - left),
      height: bounds?.height ?? Math.max(1, bottom - top)
    };
  }

  function rotationFromTransform(transform: string): int {
    if (transform.endsWith("90")) {
      return 90;
    }
    if (transform.endsWith("180")) {
      return 180;
    }
    if (transform.endsWith("270")) {
      return 270;
    }
    return 0;
  }

  function transformFromDraft(): string {
    if (draftReflected) {
      return draftRotation === 0 ? "flipped" : `flipped-${draftRotation}`;
    }
    return draftRotation === 0 ? "normal" : String(draftRotation);
  }

  function loadSelectedOutput() {
    const output = root.selectedOutput;
    if (!output) {
      return;
    }

    const mode = output.current_mode || output.modes?.[0];
    const position = root.draftPositions[output.name] || output.rect || { x: 0, y: 0 };
    root.draftResolution = mode ? `${mode.width}x${mode.height}` : "";
    const currentRefresh = Number(mode?.refresh);
    const matchingRefresh = root.refreshChoices.find(choice => choice.value === currentRefresh);
    root.draftRefreshRate = matchingRefresh
      ? matchingRefresh.value
      : (root.refreshChoices.length ? root.refreshChoices[root.refreshChoices.length - 1].value : 0);
    root.draftScale = output.scale || 1;
    root.draftX = position.x;
    root.draftY = position.y;
    root.draftRotation = root.rotationFromTransform(output.transform || "normal");
    root.draftReflected = (output.transform || "normal").startsWith("flipped");
    root.draftEnabled = output.active;
  }

  function syncDraftPositions() {
    const positions = {};
    for (const output of Dat.Displays.outputs) {
      if (output.rect) {
        positions[output.name] = { x: output.rect.x, y: output.rect.y };
      }
    }
    root.draftPositions = positions;
    root.loadSelectedOutput();
  }

  function setDraftPosition(name: string, x: int, y: int) {
    const positions = Object.assign({}, root.draftPositions);
    positions[name] = { x, y };
    root.draftPositions = positions;
    if (name === Dat.Displays.selectedOutputName) {
      root.draftX = x;
      root.draftY = y;
    }
  }

  function selectResolution(resolution: string) {
    root.draftResolution = resolution;
    if (!root.refreshChoices.some(choice => choice.value === root.draftRefreshRate)) {
      root.draftRefreshRate = root.refreshChoices.length
        ? root.refreshChoices[root.refreshChoices.length - 1].value
        : 0;
    }
  }

  function applyDraft() {
    if (!root.selectedOutput) {
      Dat.Displays.errorMessage = "Select a display before applying settings.";
      return;
    }

    const validRefreshRate = root.refreshChoices.some(choice => choice.value === root.draftRefreshRate)
      ? root.draftRefreshRate
      : (root.refreshChoices[root.refreshChoices.length - 1]?.value ?? 0);
    if (validRefreshRate <= 0) {
      Dat.Displays.errorMessage = "No supported refresh rate is available for this resolution.";
      return;
    }

    root.draftRefreshRate = validRefreshRate;
    Dat.Displays.applyOutput(
      root.selectedOutput.name,
      Number(root.draftResolution.split("x")[0]),
      Number(root.draftResolution.split("x")[1]),
      validRefreshRate,
      root.draftScale,
      root.transformFromDraft(),
      root.draftX,
      root.draftY,
      root.draftEnabled
    );
  }

  Connections {
    target: Dat.Displays

    function onOutputsChanged() {
      root.syncDraftPositions();
    }

    function onSelectedOutputNameChanged() {
      root.loadSelectedOutput();
    }
  }

  ScrollView {
    id: displayScroll

    anchors.fill: parent
    anchors.margins: 10
    clip: true
    contentWidth: availableWidth

    ColumnLayout {
      width: displayScroll.availableWidth
      spacing: 10

      Text {
        Layout.fillWidth: true
        color: Dat.Colors.current.on_surface
        font.pointSize: 16
        text: "Displays"
      }

      Components.ActionButton {
        Layout.fillWidth: true
        text: "Configure monitors"
        onClicked: monitorDialog.open()
      }

      Dialog {
        id: monitorDialog

        anchors.centerIn: Overlay.overlay
        height: Math.min(680, root.height + 460)
        modal: true
        title: "Configure monitors"
        width: Math.min(900, root.width + 200)

        background: Rectangle {
          id: monitorDialogBackground

          color: Dat.Colors.current.surface_container_high
          radius: 12
          border.color: Dat.Colors.current.outline
          border.width: 1
        }

        header: Rectangle {
          color: Dat.Colors.current.surface_container
          implicitHeight: 40
          topLeftRadius: 12
          topRightRadius: 12

          Text {
            anchors.fill: parent
            anchors.leftMargin: 16
            color: Dat.Colors.current.on_surface
            font.bold: true
            text: monitorDialog.title
            verticalAlignment: Text.AlignVCenter
          }
        }

        footer: Rectangle {
          color: Dat.Colors.current.surface_container
          implicitHeight: 52
          bottomLeftRadius: 12
          bottomRightRadius: 12

          Components.ActionButton {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.rightMargin: 10
            text: "Close"
            onClicked: monitorDialog.close()
          }
        }

        contentItem: ScrollView {
          id: monitorDialogScroll

          clip: true
          contentWidth: availableWidth
          palette.window: Dat.Colors.current.surface_container_high
          palette.windowText: Dat.Colors.current.on_surface
          palette.base: Dat.Colors.current.surface_container_low
          palette.alternateBase: Dat.Colors.current.surface_container
          palette.text: Dat.Colors.current.on_surface
          palette.button: Dat.Colors.current.surface_container
          palette.buttonText: Dat.Colors.current.on_surface
          palette.highlight: Dat.Colors.current.primary
          palette.highlightedText: Dat.Colors.current.on_primary

          ColumnLayout {
            width: monitorDialogScroll.availableWidth
            spacing: 10

            ColumnLayout {
              Layout.fillWidth: true
              spacing: 8

        Rectangle {
          id: diagram

          Layout.fillWidth: true
          Layout.preferredHeight: 230
          color: Dat.Colors.current.surface
          radius: 10
          clip: true

          readonly property real scaleFactor: Math.max(0.01, Math.min(
            (width - 20) / root.monitorLayout.width,
            (height - 20) / root.monitorLayout.height
          ))
          readonly property real offsetX: (width - root.monitorLayout.width * scaleFactor) / 2
          readonly property real offsetY: (height - root.monitorLayout.height * scaleFactor) / 2

          Repeater {
            model: Dat.Displays.outputs

            Rectangle {
              id: monitorCard

              required property var modelData

              readonly property var output: modelData
              readonly property var layoutData: root.monitorLayout.cards.find(card => card.output.name === output.name)
              readonly property var mode: output.current_mode || output.modes?.[0]

              x: diagram.offsetX + ((layoutData?.x ?? 0) - root.monitorLayout.left) * diagram.scaleFactor
              y: diagram.offsetY + ((layoutData?.y ?? 0) - root.monitorLayout.top) * diagram.scaleFactor
              width: (layoutData?.width ?? 0) * diagram.scaleFactor
              height: (layoutData?.height ?? 0) * diagram.scaleFactor
              visible: layoutData !== undefined
              color: output.active
                ? (output.name === Dat.Displays.selectedOutputName ? Dat.Colors.current.surface_container_highest : Dat.Colors.current.surface_container)
                : Dat.Colors.current.surface_container_low
              radius: 6
              border.color: output.name === Dat.Displays.selectedOutputName ? Dat.Colors.current.primary : Dat.Colors.current.outline
              border.width: output.name === Dat.Displays.selectedOutputName ? 2 : 1

              Column {
                anchors.centerIn: parent
                width: parent.width - 8
                spacing: 4

                Text {
                  width: parent.width
                  color: Dat.Colors.current.on_surface
                  elide: Text.ElideRight
                  horizontalAlignment: Text.AlignHCenter
                  text: monitorCard.output.model || monitorCard.output.name
                  font.pointSize: 9
                }

                Text {
                  width: parent.width
                  color: Dat.Colors.current.on_surface
                  horizontalAlignment: Text.AlignHCenter
                  text: monitorCard.output.active && monitorCard.mode
                    ? `${monitorCard.mode.width}×${monitorCard.mode.height}`
                    : "Disabled"
                  font.pointSize: 8
                }
              }

              TapHandler {
                onTapped: Dat.Displays.selectOutput(monitorCard.output.name)
              }

              DragHandler {
                id: monitorDrag

                target: null
                enabled: monitorCard.output.active && monitorCard.layoutData !== undefined
                property real startLayoutX: 0
                property real startLayoutY: 0
                property real startScale: 1

                onActiveChanged: {
                  if (active) {
                    Dat.Displays.selectOutput(monitorCard.output.name);
                    root.frozenDiagramBounds = {
                      left: root.monitorLayout.left,
                      top: root.monitorLayout.top,
                      width: root.monitorLayout.width,
                      height: root.monitorLayout.height
                    };
                    startLayoutX = monitorCard.layoutData.x;
                    startLayoutY = monitorCard.layoutData.y;
                    startScale = diagram.scaleFactor;
                  } else {
                    root.frozenDiagramBounds = null;
                  }
                }

                onTranslationChanged: {
                  if (active) {
                    root.setDraftPosition(
                      monitorCard.output.name,
                      Math.round(startLayoutX + translation.x / startScale),
                      Math.round(startLayoutY + translation.y / startScale)
                    );
                  }
                }
              }
            }
          }

          Text {
            anchors.centerIn: parent
            color: Dat.Colors.current.on_surface
            text: "No displays detected"
            visible: root.monitorLayout.cards.length === 0
          }

          Text {
            anchors.left: parent.left
            anchors.bottom: parent.bottom
            anchors.leftMargin: 10
            anchors.bottomMargin: 8
            color: Dat.Colors.current.on_surface_variant
            text: "Drag displays to arrange; click to select."
            font.pointSize: 9
          }
        }

        RowLayout {
          Layout.fillWidth: true

          Text {
            Layout.preferredWidth: 82
            color: Dat.Colors.current.on_surface
            text: "Display"
          }

          Components.ComboBox {
            Layout.fillWidth: true
            currentIndex: Dat.Displays.outputs.findIndex(output => output.name === Dat.Displays.selectedOutputName)
            model: root.outputChoices
            textRole: "label"
            enabled: count > 0
            onActivated: index => Dat.Displays.selectOutput(root.outputChoices[index].name)
          }

          Text {
            color: Dat.Colors.current.on_surface
            text: "Enabled"
          }

          Components.Switch {
            checked: root.draftEnabled
            enabled: root.selectedOutput !== null
            onClicked: root.draftEnabled = checked
          }
        }

        RowLayout {
          Layout.fillWidth: true

          Text {
            Layout.preferredWidth: 82
            color: Dat.Colors.current.on_surface
            text: "Resolution"
          }

          Components.ComboBox {
            Layout.fillWidth: true
            currentIndex: root.resolutionChoices.indexOf(root.draftResolution)
            model: root.resolutionChoices
            enabled: root.selectedOutput !== null && count > 0
            onActivated: index => root.selectResolution(root.resolutionChoices[index])
          }

          Text {
            Layout.preferredWidth: 48
            color: Dat.Colors.current.on_surface
            text: "Scale"
          }

          Components.ComboBox {
            Layout.fillWidth: true
            currentIndex: root.scaleChoices.findIndex(choice => choice.value === root.draftScale)
            model: root.scaleChoices
            textRole: "label"
            enabled: root.selectedOutput !== null
            onActivated: index => root.draftScale = root.scaleChoices[index].value
          }
        }

        RowLayout {
          Layout.fillWidth: true

          Text {
            Layout.preferredWidth: 82
            color: Dat.Colors.current.on_surface
            text: "Refresh rate"
          }

          Components.ComboBox {
            Layout.fillWidth: true
            currentIndex: {
              const matchingIndex = root.refreshChoices.findIndex(choice => choice.value === root.draftRefreshRate);
              return matchingIndex >= 0 ? matchingIndex : (root.refreshChoices.length > 0 ? 0 : -1);
            }
            model: root.refreshChoices.map(choice => choice.label)
            enabled: root.selectedOutput !== null && count > 0
            onCurrentIndexChanged: {
              const choice = root.refreshChoices[currentIndex];
              if (choice && root.draftRefreshRate !== choice.value) {
                root.draftRefreshRate = choice.value;
              }
            }
            onActivated: index => root.draftRefreshRate = root.refreshChoices[index].value
          }

          Text {
            Layout.preferredWidth: 48
            color: Dat.Colors.current.on_surface
            text: "Rotation"
          }

          Components.ComboBox {
            Layout.fillWidth: true
            currentIndex: root.rotationChoices.findIndex(choice => choice.value === root.draftRotation)
            model: root.rotationChoices
            textRole: "label"
            enabled: root.selectedOutput !== null
            onActivated: index => root.draftRotation = root.rotationChoices[index].value
          }
        }

        RowLayout {
          Layout.fillWidth: true

          Text {
            Layout.preferredWidth: 82
            color: Dat.Colors.current.on_surface
            text: "Reflection"
          }

          Components.ComboBox {
            Layout.fillWidth: true
            currentIndex: root.reflectionChoices.findIndex(choice => choice.value === root.draftReflected)
            model: root.reflectionChoices
            textRole: "label"
            enabled: root.selectedOutput !== null
            onActivated: index => root.draftReflected = root.reflectionChoices[index].value
          }

          Text {
            Layout.preferredWidth: 48
            color: Dat.Colors.current.on_surface
            text: "Position"
          }

          Text {
            color: Dat.Colors.current.on_surface
            text: "X"
          }

          Components.SpinBox {
            Layout.fillWidth: true
            from: -16384
            to: 16384
            value: root.draftX
            enabled: root.selectedOutput !== null
            onValueModified: root.setDraftPosition(Dat.Displays.selectedOutputName, value, root.draftY)
          }

          Text {
            color: Dat.Colors.current.on_surface
            text: "Y"
          }

          Components.SpinBox {
            Layout.fillWidth: true
            from: -16384
            to: 16384
            value: root.draftY
            enabled: root.selectedOutput !== null
            onValueModified: root.setDraftPosition(Dat.Displays.selectedOutputName, root.draftX, value)
          }
        }
      }

      RowLayout {
        Layout.fillWidth: true

        Text {
          Layout.fillWidth: true
          color: Dat.Colors.current.on_surface_variant
          elide: Text.ElideRight
          text: !root.selectedOutput
            ? "Select a display to configure it."
            : root.refreshChoices.length === 0
              ? "No supported refresh rate is available for this resolution."
              : !root.draftEnabled && root.selectedOutput.active
                ? (root.activeOutputCount <= 1
                  ? "At least one display must remain enabled."
                  : "Disabling an output may move its workspace and windows.")
                : "Changes apply to this Sway session only. Primary-display and mirroring controls are unavailable."
          font.pointSize: 9
        }

        Components.ActionButton {
          text: Dat.Displays.applying ? "Applying…" : "Apply"
          enabled: root.selectedOutput !== null
            && root.draftResolution.length > 0
            && root.refreshChoices.length > 0
            && (root.draftEnabled || !root.selectedOutput.active || root.activeOutputCount > 1)
            && !Dat.Displays.applying

          onClicked: {
            if (!root.draftEnabled && root.selectedOutput.active) {
              disableConfirmation.open();
            } else {
              root.applyDraft();
            }
          }
        }
      }

      Text {
        Layout.fillWidth: true
        color: Dat.Colors.current.error
        elide: Text.ElideRight
        text: Dat.Displays.errorMessage
        visible: text.length > 0
      }
          }
        }
      }

      Rectangle {
        Layout.fillWidth: true
        color: Dat.Colors.current.outline
        implicitHeight: 1
      }

      Gen.TweakToggle {
        Layout.fillWidth: true
        active: Dat.Config.data.displayEyeMode
        text: "Eye comfort"

        onClicked: () => Dat.Display.setEyeMode(!Dat.Config.data.displayEyeMode)
      }

      RowLayout {
        Layout.fillWidth: true

        Text {
          Layout.fillWidth: true
          color: Dat.Colors.current.on_surface
          text: "Display brightness"
        }

        Text {
          color: Dat.Colors.current.primary
          text: `${Dat.Brightness.percent}%`
        }
      }

      Slider {
        Layout.fillWidth: true
        from: 1
        stepSize: 1
        to: 100
        value: Dat.Brightness.percent

        onPressedChanged: {
          if (!pressed) {
            Dat.Brightness.setPercent(value);
          }
        }
      }

      Text {
        Layout.fillWidth: true
        color: Dat.Colors.current.error
        elide: Text.ElideRight
        text: Dat.Brightness.errorMessage
          || (Dat.Brightness.ready ? "" : "Install brightnessctl and grant backlight access.")
        visible: text.length > 0
      }

      RowLayout {
        Layout.fillWidth: true

        Text {
          Layout.fillWidth: true
          color: Dat.Colors.current.on_surface
          text: "Color temperature"
        }

        Text {
          color: Dat.Colors.current.primary
          text: `${Dat.Config.data.displayTemperature} K`
        }
      }

      Slider {
        id: temperatureSlider

        LayoutMirroring.enabled: true
        LayoutMirroring.childrenInherit: true
        Layout.fillWidth: true
        from: 2500
        stepSize: 100
        to: 6500
        value: Dat.Config.data.displayTemperature

        background: Rectangle {
          x: temperatureSlider.leftPadding
          y: temperatureSlider.topPadding + temperatureSlider.availableHeight / 2 - height / 2
          implicitWidth: 200
          implicitHeight: 6
          width: temperatureSlider.availableWidth
          height: implicitHeight
          radius: height / 2

          gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: "#64B5F6" }
            GradientStop { position: 0.5; color: "#FFD180" }
            GradientStop { position: 1.0; color: "#FF7043" }
          }
        }

        onPressedChanged: {
          if (!pressed) {
            Dat.Display.setTemperature(value);
          }
        }
      }

      Text {
        Layout.fillWidth: true
        color: Dat.Colors.current.error
        elide: Text.ElideRight
        text: Dat.Display.errorMessage
        visible: text.length > 0
      }
    }
  }

  Dialog {
    id: disableConfirmation

    anchors.centerIn: Overlay.overlay
    width: 420
    modal: true
    title: "Disable display?"

    background: Rectangle {
      id: disableDialogBackground

      color: Dat.Colors.current.surface_container_high
      radius: 12
      border.color: Dat.Colors.current.outline
      border.width: 1
    }

    header: Rectangle {
      color: Dat.Colors.current.surface_container
      implicitHeight: 40
      topLeftRadius: 12
      topRightRadius: 12

      Text {
        anchors.fill: parent
        anchors.leftMargin: 16
        color: Dat.Colors.current.on_surface
        font.bold: true
        text: disableConfirmation.title
        verticalAlignment: Text.AlignVCenter
      }
    }

    contentItem: Text {
      color: Dat.Colors.current.on_surface
      text: "Disabling this display may move its workspaces and windows to another display."
      wrapMode: Text.Wrap
      horizontalAlignment: Text.AlignHCenter
      verticalAlignment: Text.AlignVCenter
      padding: 18
    }

    footer: Rectangle {
      color: Dat.Colors.current.surface_container
      implicitHeight: 52
      bottomLeftRadius: 12
      bottomRightRadius: 12

      RowLayout {
        anchors.fill: parent
        anchors.margins: 8
        spacing: 8

        Item {
          Layout.fillWidth: true
        }

        Components.ActionButton {
          text: "Cancel"
          onClicked: disableConfirmation.close()
        }

        Components.ActionButton {
          text: "Disable"

          onClicked: {
            disableConfirmation.close();
            root.applyDraft();
          }
        }
      }
    }
  }
}
