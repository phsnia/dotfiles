import QtQuick
import qs.Data as Dat
import qs.Generics as Gen

Rectangle {
  height: 64
  radius: 8
  color: Dat.Theme.cardColor

  Column {
    anchors { left: parent.left; leftMargin: 12; right: controls.left; verticalCenter: parent.verticalCenter }
    clip: true
    Text {
      width: parent.width; elide: Text.ElideRight
      text: Dat.Player.player ? (Dat.Player.player.trackTitle || "Unknown") : "Nothing playing"
      color: Dat.Theme.fg; font.family: Dat.Theme.fontText; font.pointSize: Dat.Theme.textSize; font.bold: true
    }
    Text {
      width: parent.width; elide: Text.ElideRight
      text: Dat.Player.player ? Dat.Player.player.trackArtist : ""
      color: Dat.Theme.occupied; font.family: Dat.Theme.fontText; font.pointSize: Dat.Theme.textSize - 1
    }
  }

  Gen.MediaControls {
    id: controls
    anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
    spacing: 10
  }
}
