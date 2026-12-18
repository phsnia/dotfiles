import QtQuick
import qs.Generics as Gen

Gen.BarText {
  id: root
  property string now: ""
  text: now

  Timer {
    interval: 1000
    running: true
    repeat: true
    triggeredOnStart: true
    onTriggered: root.now = Qt.formatDateTime(new Date(), "yyyy-MM-dd HH:mm:ss")
  }
}
