pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Networking

// Shared wired/wireless state. Wired wins whenever a cable has link.
Singleton {
  id: root

  readonly property var wifiDevice: {
    const vals = Networking.devices?.values;
    if (!vals) return null;
    for (var i = 0; i < vals.length; i++) {
      if (vals[i].type === DeviceType.Wifi) return vals[i];
    }
    return null;
  }

  readonly property var wiredDevice: {
    const vals = Networking.devices?.values;
    if (!vals) return null;
    var fallback = null;
    for (var i = 0; i < vals.length; i++) {
      const dev = vals[i];
      // nmManaged filters out docker veth/bridge interfaces.
      if (dev.type !== DeviceType.Wired || !dev.nmManaged) continue;
      if (dev.hasLink) return dev;
      if (!fallback) fallback = dev;
    }
    return fallback;
  }

  readonly property var wiredNetwork: wiredDevice?.network ?? null
  readonly property bool wiredLink: !!wiredDevice && wiredDevice.hasLink
  readonly property bool wiredConnected: !!wiredDevice && wiredDevice.connected
  readonly property int wiredState: wiredDevice?.state ?? ConnectionState.Unknown
  readonly property int wiredSpeed: wiredDevice?.linkSpeed ?? 0

  readonly property var activeWifi: {
    const nets = wifiDevice?.networks?.values;
    if (!nets) return null;
    for (var i = 0; i < nets.length; i++) {
      if (nets[i].connected) return nets[i];
    }
    return null;
  }

  readonly property string kind: wiredLink ? "wired" : activeWifi ? "wifi" : "none"

  readonly property string label: {
    if (wiredLink) return wiredConnected && wiredNetwork?.name ? wiredNetwork.name : "Ethernet";
    if (activeWifi) return activeWifi.name;
    return "";
  }

  readonly property string icon: {
    if (wiredLink) return wiredState === ConnectionState.Connecting ? "sync" : "settings_ethernet";
    if (activeWifi) {
      const s = activeWifi.signalStrength;
      if (s > 0.75) return "signal_wifi_4_bar";
      if (s > 0.50) return "network_wifi_3_bar";
      if (s > 0.25) return "network_wifi_2_bar";
      return "network_wifi_1_bar";
    }
    return Networking.wifiEnabled ? "signal_wifi_off" : "wifi_off";
  }

  readonly property string detail: {
    if (!wiredDevice) return "";
    if (!wiredLink) return "No cable";
    if (wiredConnected) return "Connected";
    if (wiredState === ConnectionState.Connecting) return "Connecting…";
    return "No connection";
  }

  readonly property string wiredSpeedLabel: {
    const speed = wiredSpeed;
    if (!wiredLink || speed <= 0) return "";
    if (speed >= 1000) return (speed / 1000).toFixed(1) + " Gbps";
    return speed + " Mbps";
  }
}
