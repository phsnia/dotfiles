pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.UPower

Singleton {
  readonly property var battery: UPower.displayDevice
  readonly property real percent: battery ? (battery.percentage <= 1 ? battery.percentage * 100 : battery.percentage) : 0
  readonly property string label: battery && battery.isPresent
    ? (UPower.onBattery ? "BAT " : "CHG ") + Math.round(percent) + "%"
    : "BAT --"
}
