import QtQuick
import QtQuick.Layouts
import QtQuick.Effects

import qs.Data as Dat
import qs.Widgets as Wid

Item {
  id: root

  // The kuru kuru is a finite state machine:
  //   IDLE --press--> SPINNING --release--> DECAYING --speed=0.8--> IDLE
  // `form`, `particles` and the visuals are outputs of the current state.
  property string kuruState: "IDLE"
  property string form: "HERTA"
  property real speed: 0.8
  property bool playing: false
  property bool particles: false
  property bool formArmed: true

  function press() {
    kuruState = "SPINNING";
  }

  function release() {
    if (kuruState !== "SPINNING") {
      return;
    }
    kuruState = (speed > 0.8) ? "DECAYING" : "IDLE";
  }

  function step() {
    if (kuruState === "SPINNING") {
      speed += 0.1;
    } else if (kuruState === "DECAYING") {
      speed -= 0.05;
      if (speed <= 0.8) {
        speed = 0.8;
        kuruState = "IDLE";
      }
    }

    if (formArmed && speed > 8) {
      form = (form === "HERTA") ? "THE_HERTA" : "HERTA";
      formArmed = false;
    }
    if (!formArmed && speed < 7) {
      formArmed = true;
    }

    if (!particles && speed > 5) {
      particles = true;
    }
    if (particles && speed < 1) {
      particles = false;
    }
  }

  Connections {
    function onNotchStateChanged() {
      if (Dat.Globals.notchState === "FULLY_EXPANDED") {
        root.playing = true;
      }
    }

    target: Dat.Globals
  }

  Timer {
    interval: 50
    repeat: true
    running: root.kuruState !== "IDLE"
    onTriggered: root.step()
  }

  Timer {
    interval: 500
    running: Dat.Globals.notchState !== "FULLY_EXPANDED" && root.playing
    onTriggered: root.playing = false
  }

  RowLayout {
    anchors.fill: parent

    Rectangle {
      Layout.fillHeight: true
      Layout.fillWidth: true
      Layout.preferredWidth: 1.45
      color: "transparent"

      RowLayout {
        anchors.fill: parent
        spacing: 10

        Text {
          id: muteIcon

          property bool muted: false

          Layout.fillHeight: true
          Layout.fillWidth: true
          Layout.leftMargin: 10
          color: Dat.Colors.current.on_surface
          font.family: Dat.Config.data.fontNerd
          horizontalAlignment: Text.AlignRight
          text: (muted) ? "󰖁" : "󰕾"
          verticalAlignment: Text.AlignVCenter

          MouseArea {
            anchors.fill: parent

            onClicked: parent.muted = !parent.muted
          }
        }

        Text {
          id: kuruText

          Layout.fillHeight: true
          Layout.fillWidth: true
          color: Dat.Colors.current.on_surface
          horizontalAlignment: Text.AlignLeft
          text: "くるくる～――っと。"
          verticalAlignment: Text.AlignVCenter
        }
      }

      Wid.NotifDots {
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 10
        anchors.horizontalCenter: parent.horizontalCenter
        color: Dat.Colors.current.surface_container
        height: 35
        radius: 20
      }
    }

    ColumnLayout {
      Layout.fillHeight: true
      Layout.fillWidth: true
      Layout.preferredWidth: 1

      Rectangle { // the hando that squishes the kuru kuru
        id: squishRect

        Layout.fillWidth: true
        color: "transparent"
        implicitHeight: 0
        state: root.kuruState === "SPINNING" ? "SQUISH" : "NOSQUISH"

        states: [
          State {
            name: "NOSQUISH"

            PropertyChanges {
              squishRect.implicitHeight: 0
            }
          },
          State {
            name: "SQUISH"

            PropertyChanges {
              squishRect.implicitHeight: 40
            }
          }
        ]
        transitions: [
          Transition {
            from: "NOSQUISH"
            to: "SQUISH"

            NumberAnimation {
              duration: 100
              easing.bezierCurve: Dat.MaterialEasing.standardAccel
              property: "implicitHeight"
            }
          },
          Transition {
            from: "SQUISH"
            to: "NOSQUISH"

            NumberAnimation {
              duration: Dat.MaterialEasing.standardDecelTime
              easing.bezierCurve: Dat.MaterialEasing.standardDecel
              property: "implicitHeight"
            }
          }
        ]
      }

      Rectangle {
        id: gifRect

        Layout.fillHeight: true
        Layout.fillWidth: true
        color: "transparent"
        state: root.form

        states: [
          State {
            name: "HERTA"

            PropertyChanges {
              big.opacity: 0
              big.visible: false
              smoll.opacity: 1
              smoll.visible: true
            }
          },
          State {
            name: "THE_HERTA"

            PropertyChanges {
              big.opacity: 1
              big.visible: true
              smoll.opacity: 0
              smoll.visible: false
            }
          }
        ]
        transitions: [
          Transition {
            from: "HERTA"
            to: "THE_HERTA"

            SequentialAnimation {
              PropertyAction {
                property: "visible"
                target: big
              }

              NumberAnimation {
                duration: 500
                easing.type: Easing.Linear
                property: "opacity"
                targets: [big, smoll]
              }

              PropertyAction {
                property: "visible"
                target: smoll
              }
            }
          },
          Transition {
            from: "THE_HERTA"
            to: "HERTA"

            SequentialAnimation {
              PropertyAction {
                property: "visible"
                target: smoll
              }

              NumberAnimation {
                duration: 500
                easing.type: Easing.Linear
                property: "opacity"
                targets: [big, smoll]
              }

              PropertyAction {
                property: "visible"
                target: big
              }
            }
          }
        ]

        AnimatedImage {
          id: smoll

          anchors.fill: parent
          anchors.rightMargin: 8
          fillMode: Image.PreserveAspectCrop
          horizontalAlignment: Image.AlignRight
          playing: root.playing && smoll.visible
          source: Dat.Paths.assets + "hertaa1.gif"
          speed: root.speed
        }

        AnimatedImage {
          id: big

          anchors.bottomMargin: -13
          anchors.fill: parent
          fillMode: Image.PreserveAspectFit
          horizontalAlignment: Image.AlignRight
          playing: root.playing && big.visible
          source: Dat.Paths.assets + "seseren-the-herta.gif"
          speed: root.speed
        }

        MouseArea {
          acceptedButtons: Qt.LeftButton
          anchors.fill: parent

          onPressedChanged: {
            if (pressed) {
              root.press();
            } else {
              root.release();
            }

            if (muteIcon.muted) {
              return;
            }
            if (Math.round((Math.random() * 10)) % 2 == 0) {
              // kurukuru.play();
              kuruText.text = "くるくる～――っと。";
            } else {
              // kururin.play();
              kuruText.text = "くるりん～っと。";
            }
          }
        }
      }
    }
  }

  Wid.KuruParticleSystem {
    id: pSystem

    anchors.bottom: parent.bottom
    anchors.right: parent.right
    anchors.top: parent.top
    layer.enabled: true
    rateMultiplier: root.speed
    running: root.particles
    visible: false
    width: 700
  }

  MultiEffect {
    anchors.fill: pSystem
    maskEnabled: true
    maskSource: mask
    maskSpreadAtMin: 1.0
    maskThresholdMax: 1.0
    maskThresholdMin: 0.5
    source: pSystem
  }

  Item {
    id: mask

    height: pSystem.height
    layer.enabled: true
    visible: false
    width: pSystem.width

    Rectangle {
      anchors.fill: parent
      bottomLeftRadius: 20
      bottomRightRadius: 20
    }
  }
}
