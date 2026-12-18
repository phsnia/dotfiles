pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
  property alias data: adapter

  FileView {
    id: file
    path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/quickshell-polybar/config.json"
    blockLoading: true
    watchChanges: true

    onFileChanged: reload()
    onAdapterUpdated: writeAdapter()
    onLoadFailed: error => { if (error === FileViewError.FileNotFound) writeAdapter() }

    JsonAdapter {
      id: adapter

      property string fontText: "Comic Mono"
      property string fontIcon: "Symbols Nerd Font"
      property int textSize: 10
      property int iconSize: 12
      property int textNudge: 2
      property int barHeight: 24
      property int titleWidth: 200
      property int windowTitleWidth: 240
      property int nightTemperature: 6500
      property int nightLastTemperature: 4000
    }
  }
}
