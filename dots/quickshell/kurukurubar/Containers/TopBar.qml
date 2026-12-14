import QtQuick
import QtQuick.Layouts

import qs.Data as Dat
import qs.Widgets as Wid

RowLayout {
  id: root

  property alias recordingButton: recordingDotButton
  property string outputName: ""

  // Left
  Item {
    Layout.fillHeight: true
    Layout.fillWidth: true

    RowLayout {
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter

      RowLayout {
        spacing: 5

        Wid.WorkspacePill {
          Layout.leftMargin: 5
          Layout.fillWidth: false
          outputName: root.outputName
        }

        Wid.RecordingDot {
          id: recordingDotButton

          implicitHeight: 20
          implicitWidth: 20
        }

        Wid.CompositorPill {
          Layout.fillWidth: false
        }

        Wid.MprisDot {
          implicitHeight: 20
          implicitWidth: 20
          radius: 20
        }
      }

      Text {
        Layout.fillWidth: true
        color: Dat.Colors.current.secondary
        elide: Text.ElideRight
        font.pointSize: 10
        font.family: Dat.Config.data.fontFamily
        text: Dat.Globals.nowPlaying?.trackTitle ?? ""
        visible: text.length > 0
      }
    }
  }

  // Center
  Item {
    Layout.fillHeight: true
    implicitWidth: timePill.implicitWidth + 12

    Wid.TimePill {
      id: timePill
    }
  }

  // Right
  Item {
    Layout.fillHeight: true
    Layout.fillWidth: true

    RowLayout {
      anchors.bottom: parent.bottom
      anchors.right: parent.right
      anchors.top: parent.top
      layoutDirection: Qt.RightToLeft
      spacing: 8

      Text {
        Layout.fillWidth: false
        // little arrow to toggle notch expand states
        Layout.rightMargin: 5
        color: Dat.Colors.current.primary
        font.pointSize: 11
        font.family: Dat.Config.data.fontFamily
        text: (Dat.Globals.notchState == "FULLY_EXPANDED") ? "" : ""
        verticalAlignment: Text.AlignVCenter

        MouseArea {
          anchors.fill: parent

          onClicked: mevent => {
            if (Dat.Globals.notchState == "EXPANDED") {
              Dat.Globals.notchState = "FULLY_EXPANDED";
              return;
            }

            Dat.Globals.notchState = "EXPANDED";
          }
        }
      }

      Wid.BatteryPill {
        implicitHeight: 20
        radius: 20
      }

      Wid.AudioSwiper {
        implicitHeight: 20
        radius: 20
      }

      Wid.NetworkPill {
        implicitHeight: 20
      }

      Wid.InputMethodPill {
        implicitHeight: 20
      }

      Wid.BrightnessDot {
        implicitHeight: 20
        implicitWidth: 20
        radius: 20
      }
    }
  }
}
