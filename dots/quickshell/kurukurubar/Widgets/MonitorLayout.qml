import QtQuick
import QtQuick.Layouts

import qs.Data as Dat

Rectangle {
  id: root

  property var draftPositions: ({})
  property var frozenDiagramBounds: null
  readonly property var monitorLayout: root.createMonitorLayout()

  signal positionChanged(string name, int x, int y)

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

  Repeater {
    model: Dat.Displays.outputs

    Rectangle {
      id: monitorCard

      required property var modelData

      readonly property var output: modelData
      readonly property var layoutData: root.monitorLayout.cards.find(card => card.output.name === output.name)
      readonly property var mode: output.current_mode || output.modes?.[0]

      x: root.offsetX + ((layoutData?.x ?? 0) - root.monitorLayout.left) * root.scaleFactor
      y: root.offsetY + ((layoutData?.y ?? 0) - root.monitorLayout.top) * root.scaleFactor
      width: (layoutData?.width ?? 0) * root.scaleFactor
      height: (layoutData?.height ?? 0) * root.scaleFactor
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
            startScale = root.scaleFactor;
          } else {
            root.frozenDiagramBounds = null;
          }
        }

        onTranslationChanged: {
          if (active) {
            root.positionChanged(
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
