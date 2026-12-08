pragma Singleton

import QtQuick
import Quickshell

import qs.Data as Dat

Singleton {
  readonly property int controlHeight: 28
  readonly property int controlRadius: 6
  readonly property int fontPointSize: 10
  readonly property int horizontalPadding: 8
  readonly property color disabledSurface: Dat.Colors.current.surface_container_low
  readonly property color disabledText: Dat.Colors.current.on_surface_variant
  readonly property color focus: Dat.Colors.current.primary
  readonly property color outline: Dat.Colors.current.outline_variant
  readonly property color pressedSurface: Dat.Colors.current.surface_container_low
  readonly property color selectedSurface: Dat.Colors.current.primary_container
  readonly property color selectedText: Dat.Colors.current.on_primary_container
  readonly property color surface: Dat.Colors.current.surface_container
  readonly property color text: Dat.Colors.current.on_surface
}
