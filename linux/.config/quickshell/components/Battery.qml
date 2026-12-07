import QtQuick
import QtQuick.Layouts
import Quickshell.Services.UPower
import "../Colors.js" as C

StatusText {
    visible: UPower.displayDevice && UPower.displayDevice.isPresent

    text: {
        var dev = UPower.displayDevice
        if (!dev || !dev.isPresent) return ""
        var pct = Math.round(dev.percentage)
        var icon = dev.state === UPowerDeviceState.Charging ? "▲"
                 : dev.state === UPowerDeviceState.FullyCharged ? "●"
                 : "◄"
        return "[" + pct + "% " + icon + "]"
    }
}
