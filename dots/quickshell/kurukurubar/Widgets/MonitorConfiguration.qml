import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import "../Data/displaySession.js" as Session
import qs.Components as Components
import qs.Data as Dat

ColumnLayout {
  id: root

  property real dialogHostWidth: 0
  property real dialogHostHeight: 0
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
  readonly property int activeOutputCount: Dat.Displays.outputs.filter(output => output.active).length
  readonly property Item monitorDialogInputRegion: monitorDialog.frameBackground
  readonly property Item monitorDialogContentInputRegion: monitorDialogScroll
  readonly property Item disableDialogInputRegion: disableConfirmation.frameBackground
  readonly property Item applyConfirmationInputRegion: applyConfirmation.frameBackground
  property var session: Session.initial()
  readonly property bool rollbackInProgress: root.session.phase === Session.REVERTING
  readonly property int confirmationSeconds: root.session.secondsLeft
  readonly property string confirmationStatus: root.session.status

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

  Component.onCompleted: Qt.callLater(root.syncDraftPositions)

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

  function captureOutputState(output): var {
    const mode = output.current_mode || output.modes?.[0];
    if (!mode) {
      return null;
    }

    const draftPosition = root.draftPositions[output.name];
    return {
      name: output.name,
      width: Number(mode.width),
      height: Number(mode.height),
      refreshRate: Number(mode.refresh),
      scale: Number(output.scale ?? 1),
      transform: output.transform || "normal",
      x: Number(output.rect?.x ?? draftPosition?.x ?? 0),
      y: Number(output.rect?.y ?? draftPosition?.y ?? 0),
      enabled: Boolean(output.active)
    };
  }

  function submitOutputState(state): bool {
    return Dat.Displays.applyOutput(
      state.name,
      state.width,
      state.height,
      state.refreshRate,
      state.scale,
      state.transform,
      state.x,
      state.y,
      state.enabled
    );
  }

  function dispatch(event, payload) {
    const next = Session.reduce(root.session, event, payload);

    if (next === root.session) {
      return;
    }

    root.session = next;

    const showDialog = next.phase !== Session.IDLE;
    if (showDialog && !applyConfirmation.visible) {
      applyConfirmation.open();
    } else if (!showDialog && applyConfirmation.visible) {
      applyConfirmation.close();
    }

    if (next.action === "apply" && !root.submitOutputState(next.target)) {
      root.dispatch("rejected", { error: Dat.Displays.errorMessage });
    } else if (next.action === "revert" && !root.submitOutputState(next.snapshot)) {
      root.dispatch("revertStartFailed", { error: Dat.Displays.errorMessage });
    }
  }

  function keepDisplaySettings() {
    root.dispatch("keep");
  }

  function revertDisplaySettings() {
    root.dispatch("revert");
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

    const rollbackState = root.captureOutputState(root.selectedOutput);
    if (!rollbackState || rollbackState.refreshRate <= 0) {
      Dat.Displays.errorMessage = "Could not capture the current display settings for rollback.";
      return;
    }

    root.draftRefreshRate = validRefreshRate;
    root.dispatch("apply", {
      target: {
        name: root.selectedOutput.name,
        width: Number(root.draftResolution.split("x")[0]),
        height: Number(root.draftResolution.split("x")[1]),
        refreshRate: validRefreshRate,
        scale: root.draftScale,
        transform: root.transformFromDraft(),
        x: root.draftX,
        y: root.draftY,
        enabled: root.draftEnabled
      },
      snapshot: rollbackState
    });
  }

  Connections {
    target: Dat.Displays

    function onOutputsChanged() {
      Qt.callLater(root.syncDraftPositions);
    }

    function onSelectedOutputNameChanged() {
      Qt.callLater(root.loadSelectedOutput);
    }

    function onApplyFinished(success) {
      root.dispatch("result", { success, error: Dat.Displays.errorMessage });
    }
  }

  Timer {
    interval: 1000
    repeat: true
    running: root.session.phase === Session.CONFIRMING
    onTriggered: root.dispatch("tick")
  }

  Components.ActionButton {
    Layout.fillWidth: true
    text: "Configure monitors"
    onClicked: monitorDialog.open()
  }

  MonitorDialogFrame {
    id: monitorDialog

    height: Math.min(520, root.dialogHostHeight + 460)
    title: "Configure monitors"
    width: Math.min(900, Math.max(640, root.dialogHostWidth + 200))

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

          MonitorLayout {
            draftPositions: root.draftPositions
            onPositionChanged: (name, x, y) => root.setDraftPosition(name, x, y)
          }

          MonitorSettingsForm {
            Layout.fillWidth: true
            controller: root

            onApplyRequested: {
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

  MonitorDialogFrame {
    id: applyConfirmation

    closePolicy: Popup.NoAutoClose
    title: "Keep display settings?"
    width: 420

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
          text: root.confirmationSeconds > 0
            ? `Keep changes (${root.confirmationSeconds}s)`
            : "Keep changes"
          enabled: !root.rollbackInProgress && !Dat.Displays.applying
          onClicked: root.keepDisplaySettings()
        }

        Components.ActionButton {
          text: "Revert now"
          enabled: !root.rollbackInProgress && !Dat.Displays.applying
          onClicked: root.revertDisplaySettings()
        }
      }
    }
  }

  MonitorDialogFrame {
    id: disableConfirmation

    width: 420
    title: "Disable display?"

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

  component MonitorDialogFrame: Dialog {
    id: frame

    anchors.centerIn: Overlay.overlay
    modal: true

    readonly property Item frameBackground: chrome

    background: Rectangle {
      id: chrome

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
        text: frame.title
        verticalAlignment: Text.AlignVCenter
      }
    }
  }
}
