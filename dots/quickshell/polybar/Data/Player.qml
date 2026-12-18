pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Mpris

Singleton {
  readonly property var players: Mpris.players.values
  readonly property var player: players.length > 0 ? players[0] : null
  readonly property bool playing: player ? player.isPlaying : false
  readonly property string track: {
    if (!player) return ""
    const a = player.trackArtist
    const t = player.trackTitle
    return (a && t) ? a + " - " + t : (t || "")
  }

  function previous() { if (player) player.previous() }
  function toggle() { if (player) player.togglePlaying() }
  function next() { if (player) player.next() }
}
