import QtQuick
import QtQuick.Layouts
import Quickshell
import "../Colors.js" as C

StatusText {
    property var clock: SystemClock { precision: SystemClock.Minutes }
    text: "[" + Qt.formatDateTime(clock.date, "hh:mm") + "]"
}
