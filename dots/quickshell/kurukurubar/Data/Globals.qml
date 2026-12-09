pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Mpris

import qs.Data as Dat

Singleton {
  id: root

  property string actWinName: activeWindow?.activated ? activeWindow?.appId : "desktop"
  readonly property Toplevel activeWindow: ToplevelManager.activeToplevel
  property string hostName: "KuruMi"
  property real mprisDotRotation: 0
  readonly property var nowPlaying: Mpris.players.values.find(player => player.isPlaying) ?? null
  property bool notchHovered: false
  property bool recordingMenuOpen: false
  property bool obsRecording: false

  function sendObsRequest(requestType: string) {
    if (!obsStatusMonitor.running) {
      console.error(`Cannot send OBS request ${requestType}: status monitor is not running`);
      return;
    }

    obsStatusMonitor.write(`${JSON.stringify({ requestType })}\n`);
  }

  Process {
    id: obsStatusMonitor

    command: ["node", decodeURIComponent(Qt.resolvedUrl("ObsRecordStatus.mjs").toString().replace("file://", ""))]
    running: true
    stdinEnabled: true

    onExited: {
      root.obsRecording = false;
      obsRestartTimer.start();
    }

    stdout: SplitParser {
      onRead: line => {
        try {
          const status = JSON.parse(line);
          if (typeof status.recording == "boolean") {
            root.obsRecording = status.recording;
          }
        } catch (error) {
          console.error(`Invalid OBS status: ${error}`);
        }
      }
    }

    stderr: SplitParser {
      onRead: line => console.warn(`[OBS status] ${line}`)
    }
  }

  Timer {
    id: obsRestartTimer

    interval: 5000
    onTriggered: obsStatusMonitor.running = true
  }

  // experimental, not reallllyyy recommended
  property real notchScale: 1

  // one of "COLLAPSED", "EXPANDED", "FULLY_EXPANDED"
  property string notchState: "COLLAPSED"

  // one of "HIDDEN", "POPUP", "INBOX"
  property string notifState: "HIDDEN"

  // SettingsView State
  // 0 => Power
  // 1 => Audio
  // 2 => Network
  // 3 => Kuru
  property int settingsTabIndex: 0

  // Central Panel SwipeView stuff
  // 0 => Home
  // 1 => Calendar
  // 2 => System
  // 3 => Mpris
  // 4 => SettingsView
  // 5 => Displays
  property int swipeIndex: 0

  // fixes issue where bar starts collapsed when reserved shell is turned on
  // thanks syncqtc for noticing it :>
  Component.onCompleted: {
    // Config is loaded synchronously now, so reservedShell may already be true
    // and its change signal never fires.
    syncReservedShell();
    Dat.Config.data.reservedShellChanged.connect(syncReservedShell);

    function syncReservedShell() {
      if (notchState == "COLLAPSED" && Dat.Config.data.reservedShell) {
        notchState = "EXPANDED";
      }
    }
  }
}
