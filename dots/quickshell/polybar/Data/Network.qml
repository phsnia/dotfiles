pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Networking

Singleton {
  readonly property var wifi: {
    const ds = Networking.devices.values
    for (let i = 0; i < ds.length; i++)
      if (ds[i].type === DeviceType.Wifi) return ds[i]
    return null
  }
  readonly property var network: wifi ? wifi.networks.values.find(n => n.connected) : null
  readonly property string label: network
    ? "W: " + network.name + " " + Math.round(network.signalStrength * 100) + "%"
    : "W: down"
}
