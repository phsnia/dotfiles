import QtQuick
import qs.Data as Dat

Column {
  Text {
    text: { const h = new Date().getHours(); return h < 12 ? "Good morning" : h < 18 ? "Good afternoon" : "Good evening" }
    color: Dat.Theme.active; font.family: Dat.Theme.fontText; font.pointSize: Dat.Theme.textSize + 4; font.bold: true
  }
  Text {
    text: Qt.formatDate(new Date(), "dddd d MMMM")
    color: Dat.Theme.occupied; font.family: Dat.Theme.fontText; font.pointSize: Dat.Theme.textSize - 1
  }
}
