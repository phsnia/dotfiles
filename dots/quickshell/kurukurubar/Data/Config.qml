pragma ComponentBehavior: Bound
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

import qs.Data as Dat

Singleton {
  id: root

  property alias data: jsonData
  property alias fgGenProc: generateFg
  property string wallFg: ""

  FileView {
    id: configFile

    path: Dat.Paths.state + "/config.json"
    watchChanges: true

    onAdapterUpdated: writeAdapter()
    onFileChanged: reload()
    onLoadFailed: error => {
      // First run: write the defaults, which also creates the state directory.
      if (error === FileViewError.FileNotFound) {
        configFile.writeAdapter();
      }
    }

    // Block until the file is read so consumers see real values at startup.
    Component.onCompleted: configFile.waitForJob()

    JsonAdapter {
      id: jsonData

      property string fontFamily: "Comic Mono"
      property string fontIcon: "Material Symbols Rounded"
      property string fontNerd: "Symbols Nerd Font"
      property bool mousePsystem: false
      property bool reservedShell: false
      property bool notchHoverEnabled: true
      property bool setWallpaper: true
      property bool wallFgLayer: false
      property string wallSrc: Quickshell.env("HOME") + "/.config/background"
      property bool displayEyeMode: false
      property int displayTemperature: 4000
    }
  }

  IpcHandler {
    function setWallpaper(path: string) {
      path = Qt.resolvedUrl(path);
      jsonData.wallSrc = path;
    }

    target: "config"
  }

  Process {
    id: generateFg

    property string script: Dat.Paths.urlToPath(Qt.resolvedUrl("../scripts/extractFg.sh"))

    command: ["bash", script, Dat.Paths.urlToPath(jsonData.wallSrc), Dat.Paths.urlToPath(Dat.Paths.cache)]

    stdout: SplitParser {
      onRead: data => {
        if (/\[.*\]/.test(data)) {
          console.log(data);
        } else if (/FOREGROUND/.test(data)) {
          root.wallFg = data.split(" ")[1];
        } else {
          console.log("[EXT] " + data);
        }
      }
    }
  }

  Connections {
    function onWallFgLayerChanged() {
      onWallSrcChanged();
    }

    function onWallSrcChanged() {
      if (jsonData.wallSrc != "" && jsonData.wallFgLayer) {
        if (!generateFg.running) {
          generateFg.running = true;
        }
      }
    }

    target: jsonData
  }
}
