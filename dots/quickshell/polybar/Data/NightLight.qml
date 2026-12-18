pragma Singleton
import QtQuick
import Quickshell

Singleton {
  id: root

  readonly property int off: 6500
  readonly property int temp: Config.data.nightTemperature
  readonly property string label: temp === off ? "OFF" : temp + "K"

  function set(value) {
    const v = Math.max(2500, Math.min(off, value))
    if (v !== off) Config.data.nightLastTemperature = v
    Config.data.nightTemperature = v
  }

  function apply() {
    Quickshell.execDetached(temp === off
      ? ["gammastep", "-m", "randr", "-x"]
      : ["gammastep", "-m", "randr", "-P", "-O", String(temp)])
  }

  function step(delta) { set(temp + delta) }
  function toggle() { set(temp === off ? Config.data.nightLastTemperature : off) }

  onTempChanged: apply()
  Component.onCompleted: if (temp !== off) apply()
}
