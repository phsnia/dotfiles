import QtQuick
import qs.Data as Dat

Row {
  id: root
  property real buttonHeight: Dat.Theme.barHeight
  spacing: 4

  IconButton { height: root.buttonHeight; text: "\uf048"; onClicked: Dat.Player.previous() }
  IconButton { height: root.buttonHeight; text: Dat.Player.playing ? "\uf04c" : "\uf04b"; onClicked: Dat.Player.toggle() }
  IconButton { height: root.buttonHeight; text: "\uf051"; onClicked: Dat.Player.next() }
}
