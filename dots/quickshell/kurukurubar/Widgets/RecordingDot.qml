import QtQuick
import qs.Data as Dat

Item {
  id: root

  readonly property bool recording: Dat.Recording.running || Dat.Globals.obsRecording

  implicitHeight: 20
  implicitWidth: 20

  Rectangle {
    id: recordDot

    anchors.centerIn: parent
    color: root.recording ? "#E00000" : "#ffffff"
    height: 10
    radius: width
    width: 10
  }

  Timer {
    interval: 600
    repeat: true
    running: root.recording
    triggeredOnStart: true

    onRunningChanged: {
      if (!running) {
        recordDot.opacity = 1;
      }
    }
    onTriggered: recordDot.opacity = recordDot.opacity == 1 ? 0.3 : 1
  }

  MouseArea {
    anchors.fill: parent
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    hoverEnabled: true

    onClicked: mouse => {
      if (mouse.button == Qt.LeftButton) {
        Dat.Globals.recordingMenuOpen = false;
        Dat.Globals.sendObsRequest("StartRecord");
      } else if (mouse.button == Qt.RightButton) {
        Dat.Globals.recordingMenuOpen = !Dat.Globals.recordingMenuOpen;
      }
    }
  }
}
