pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell.Services.Mpris
import Quickshell.Io
import Quickshell

import qs.Data as Dat
import qs.Widgets as Wid
import qs.Generics as Gen

Item {
  id: view

  property bool busy: false
  property var results: []
  property bool searching: false
  readonly property string ytmusicBin: Quickshell.shellDir + "/scripts/ytmusic"

  function runSearch(query) {
    const q = (query || "").trim();
    if (!q) {
      return;
    }
    view.busy = true;
    view.results = [];
    lookupProc.command = [view.ytmusicBin, "search", q];
    lookupProc.running = true;
  }

  function playFrom(result) {
    const tracks = view.results.filter(r => r.type === "song" || r.type === "video");
    if (!tracks.length) {
      return;
    }
    const idx = Math.max(0, tracks.indexOf(result));
    const urls = tracks.map(r => "'https://music.youtube.com/watch?v=" + r.id + "'").join(" ");
    // shortcut: one shared mpv instance only; upgrade to an IPC socket if
    // multiple players/queues are ever needed.
    Quickshell.execDetached(["sh", "-c", "pkill -x mpv 2>/dev/null; exec mpv --no-video --ytdl-format=bestaudio/best --really-quiet --playlist-start=" + idx + " " + urls]);
    view.searching = false;
  }

  function openResult(result) {
    if (!result || !result.id) {
      return;
    }

    if (result.type === "playlist") {
      view.busy = true;
      lookupProc.command = [view.ytmusicBin, "tracks", result.id];
      lookupProc.running = true;
      return;
    }

    view.playFrom(result);
  }

  AnimatedImage {
    anchors.fill: parent
    fillMode: Image.PreserveAspectFit
    playing: Mpris.players.values.length == 0
    source: Dat.Paths.assets + "honkai-star-rail-hsr.gif"
  }

  Text {
    anchors.bottom: parent.bottom
    anchors.bottomMargin: 5
    anchors.horizontalCenter: parent.horizontalCenter
    color: Dat.Colors.current.on_surface
    text: "Play some music"
  }

  SwipeView {
    id: list

    anchors.fill: parent
    orientation: Qt.Vertical

    Repeater {
      model: ScriptModel {
        values: [...Mpris.players.values]
      }

      Wid.MprisItem {
        id: rect

        property int increaseOrDecrease: 0
        required property int index
        required property MprisPlayer modelData
        property bool readyToShow: false

        player: modelData
      }
    }
  }

  PageIndicator {
    id: pageIndicator

    anchors.left: parent.left
    anchors.verticalCenter: parent.verticalCenter
    count: list.count
    currentIndex: list.currentIndex
    interactive: false
    rotation: 90
    visible: this.count > 1

    delegate: Rectangle {
      id: smallrect

      required property int index

      color: (index == list.currentIndex) ? "white" : Dat.Colors.withAlpha("white", 0.5)
      height: this.width
      radius: 6
      width: 6

      Behavior on color {
        ColorAnimation {
          duration: 500
        }
      }
    }
  }

  // Search toggle (top-right, hidden while the overlay is open)
  Item {
    anchors.right: parent.right
    anchors.top: parent.top
    anchors.margins: 8
    height: 22
    visible: !view.searching
    width: 22
    z: 6

    Gen.MatIcon {
      anchors.centerIn: parent
      color: Dat.Colors.current.on_surface
      font.pixelSize: 18
      icon: "search"
    }

    MouseArea {
      anchors.fill: parent

      onClicked: {
        view.searching = true;
        searchInput.forceActiveFocus();
      }
    }
  }

  Rectangle {
    id: searchOverlay

    anchors.fill: parent
    color: Dat.Colors.withAlpha(Dat.Colors.current.surface_container_low, 0.97)
    radius: 20
    visible: view.searching
    z: 5

    ColumnLayout {
      anchors.fill: parent
      anchors.margins: 8
      spacing: 4

      RowLayout {
        Layout.fillWidth: true
        spacing: 4

        Rectangle {
          Layout.fillWidth: true
          color: Dat.Colors.withAlpha(Dat.Colors.current.on_surface, 0.08)
          height: 24
          radius: 8

          TextInput {
            id: searchInput

            anchors.fill: parent
            anchors.margins: 6
            clip: true
            color: Dat.Colors.current.on_surface
            font.family: Dat.Config.data.fontFamily
            font.pointSize: 10
            verticalAlignment: TextInput.AlignVCenter

            Keys.onEscapePressed: view.searching = false
            onAccepted: view.runSearch(text)
          }

          Text {
            anchors.fill: parent
            anchors.margins: 6
            color: Dat.Colors.withAlpha(Dat.Colors.current.on_surface, 0.5)
            font.family: Dat.Config.data.fontFamily
            font.pointSize: 10
            text: "Search YouTube Music…"
            verticalAlignment: Text.AlignVCenter
            visible: searchInput.text.length === 0
          }
        }

        Item {
          height: 22
          width: 22

          Gen.MatIcon {
            anchors.centerIn: parent
            color: Dat.Colors.current.on_surface
            font.pixelSize: 18
            icon: "close"
          }

          MouseArea {
            anchors.fill: parent

            onClicked: view.searching = false
          }
        }
      }

      Text {
        Layout.fillWidth: true
        color: Dat.Colors.current.secondary
        font.family: Dat.Config.data.fontFamily
        font.pointSize: 9
        text: view.busy ? "Searching…" : (view.results.length === 0 ? "No results" : "")
        visible: view.busy || view.results.length === 0
      }

      ListView {
        id: resultsList

        Layout.fillHeight: true
        Layout.fillWidth: true
        clip: true
        model: view.results
        spacing: 2
        visible: view.results.length > 0

        delegate: Rectangle {
          id: resultRow

          required property int index
          required property var modelData

          color: rowMouse.containsMouse ? Dat.Colors.withAlpha(Dat.Colors.current.on_surface, 0.08) : "transparent"
          height: 26
          radius: 8
          width: resultsList.width

          Text {
            anchors.left: parent.left
            anchors.leftMargin: 6
            anchors.right: durationText.left
            anchors.rightMargin: 6
            anchors.verticalCenter: parent.verticalCenter
            color: Dat.Colors.current.on_surface
            elide: Text.ElideRight
            font.family: Dat.Config.data.fontFamily
            font.pointSize: 9
            text: resultRow.modelData.title + (resultRow.modelData.artist ? " — " + resultRow.modelData.artist : "")
          }

          Text {
            id: durationText

            anchors.right: parent.right
            anchors.rightMargin: 6
            anchors.verticalCenter: parent.verticalCenter
            color: Dat.Colors.current.secondary
            font.family: Dat.Config.data.fontFamily
            font.pointSize: 8
            text: (resultRow.modelData.type === "playlist") ? "›" : (resultRow.modelData.duration || "")
          }

          MouseArea {
            id: rowMouse

            anchors.fill: parent
            hoverEnabled: true

            onClicked: view.openResult(resultRow.modelData)
          }
        }
      }
    }
  }

  Process {
    id: lookupProc

    command: [view.ytmusicBin, "search", ""]
    running: false

    stderr: SplitParser {
      onRead: line => console.warn("ytmusic:", line)
    }

    stdout: SplitParser {
      onRead: line => {
        try {
          const data = JSON.parse(line);
          if (Array.isArray(data)) {
            view.results = data;
          }
        } catch (e) {
          // partial/non-JSON output, ignore
        }
      }
    }

    onExited: view.busy = false
    onRunningChanged: {
      if (!running) {
        view.busy = false;
      }
    }
  }
}
