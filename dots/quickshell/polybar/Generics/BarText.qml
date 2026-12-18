import QtQuick
import qs.Data as Dat

Text {
  height: Dat.Theme.barHeight
  verticalAlignment: Text.AlignVCenter
  topPadding: Dat.Theme.textNudge
  font.family: Dat.Theme.fontText
  font.pointSize: Dat.Theme.textSize
  color: Dat.Theme.fg
}
