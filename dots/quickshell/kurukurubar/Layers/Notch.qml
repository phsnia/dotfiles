import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.Data as Dat
import qs.Containers as Con

WlrLayershell {
  id: notch

  required property ShellScreen modelData

  anchors.left: true
  anchors.right: true
  anchors.top: true
  color: "transparent"
  exclusionMode: ExclusionMode.Ignore
  keyboardFocus: WlrKeyboardFocus.OnDemand
  implicitHeight: screen.height * 0.65
  layer: WlrLayer.Top
  namespace: "rexies.notch.quickshell"
  screen: modelData
  surfaceFormat.opaque: false

  mask: Region {
    Region {
      item: notchRect
    }

    Region {
      item: notificationRect.visible ? notificationRect : null
    }

    Region {
      item: recordingMenu.visible ? recordingMenu : null
    }

    Region {
      item: expandedPane.monitorDialogInputRegion.visible ? expandedPane.monitorDialogInputRegion : null
    }

    Region {
      item: expandedPane.monitorDialogContentInputRegion.visible ? expandedPane.monitorDialogContentInputRegion : null
    }

    Region {
      item: expandedPane.disableDialogInputRegion.visible ? expandedPane.disableDialogInputRegion : null
    }

    Region {
      item: expandedPane.applyConfirmationInputRegion.visible ? expandedPane.applyConfirmationInputRegion : null
    }
  }

  Rectangle {
    id: notchRect

    readonly property int baseHeight: 1
    readonly property int baseWidth: 200 * notchScale
    readonly property int expandedHeight: 28
    readonly property int expandedWidth: 700 * notchScale
    readonly property int fullHeight: 190 * notchScale
    readonly property int fullWidth: this.expandedWidth
    property real notchScale: Dat.Globals.notchScale

    anchors.horizontalCenter: parent.horizontalCenter
    bottomLeftRadius: 20
    bottomRightRadius: 20
    clip: true
    color: Dat.Colors.withAlpha(Dat.Colors.current.background, (Dat.Globals.actWinName == "desktop" && Dat.Globals.notchState != "FULLY_EXPANDED") ? 0.79 : 0.89)
    state: Dat.Globals.notchState

    Behavior on color {
      ColorAnimation {
        duration: Dat.MaterialEasing.standardTime
      }
    }
    states: [
      State {
        name: "COLLAPSED"

        PropertyChanges {
          expandedPane.opacity: 0
          expandedPane.visible: false
          notchRect.height: notchRect.baseHeight
          notchRect.opacity: 0
          notchRect.width: notchRect.baseWidth
          topBar.opacity: 0
          topBar.visible: false
        }
      },
      State {
        name: "EXPANDED"

        PropertyChanges {
          expandedPane.opacity: 0
          expandedPane.visible: false
          notchRect.height: notchRect.expandedHeight
          notchRect.opacity: 1
          notchRect.width: notchRect.expandedWidth
          topBar.opacity: 1
          topBar.visible: true
        }
      },
      State {
        name: "FULLY_EXPANDED"

        PropertyChanges {
          expandedPane.opacity: 1
          expandedPane.visible: true
          notchRect.height: notchRect.fullHeight
          notchRect.opacity: 1
          notchRect.width: notchRect.fullWidth
          topBar.opacity: 1
          topBar.visible: true
        }
      }
    ]
    transitions: [
      Transition {
        from: "COLLAPSED"
        to: "EXPANDED"

        SequentialAnimation {
          PropertyAction {
            property: "visible"
            target: topBar
          }

          PropertyAction {
            property: "opacity"
            target: notchRect
          }

          ParallelAnimation {
            NumberAnimation {
              duration: Dat.MaterialEasing.standardTime * 2
              easing.bezierCurve: Dat.MaterialEasing.standard
              property: "opacity"
              target: topBar
            }

            NumberAnimation {
              duration: Dat.MaterialEasing.standardDecelTime
              easing.bezierCurve: Dat.MaterialEasing.standardDecel
              properties: "width, opacity, height"
              target: notchRect
            }
          }
        }
      },
      Transition {
        from: "EXPANDED"
        to: "COLLAPSED"

        SequentialAnimation {
          ParallelAnimation {
            NumberAnimation {
              duration: Dat.MaterialEasing.standardAccelTime
              easing.bezierCurve: Dat.MaterialEasing.standardAccel
              properties: "width, height"
              target: notchRect
            }

            NumberAnimation {
              duration: Dat.MaterialEasing.standardAccelTime
              easing.bezierCurve: Dat.MaterialEasing.standardAccel
              property: "opacity"
              target: topBar
            }
          }

          PropertyAction {
            property: "visible"
            target: topBar
          }

          PropertyAction {
            property: "opacity"
            target: notchRect
          }
        }
      },
      Transition {
        from: "EXPANDED"
        to: "FULLY_EXPANDED"

        SequentialAnimation {
          PropertyAction {
            property: "visible"
            target: expandedPane
          }

          ParallelAnimation {
            NumberAnimation {
              duration: Dat.MaterialEasing.standardDecelTime
              easing.bezierCurve: Dat.MaterialEasing.standardDecel
              property: "height"
              target: notchRect
            }

            NumberAnimation {
              duration: Dat.MaterialEasing.standardTime * 3
              easing.bezierCurve: Dat.MaterialEasing.standard
              property: "opacity"
              target: expandedPane
            }
          }
        }
      },
      Transition {
        id: fExpToExpTS

        from: "FULLY_EXPANDED"
        to: "EXPANDED"

        SequentialAnimation {
          ParallelAnimation {
            NumberAnimation {
              duration: Dat.MaterialEasing.standardTime
              easing.bezierCurve: Dat.MaterialEasing.standard
              property: "height"
              target: notchRect
            }

            NumberAnimation {
              duration: Dat.MaterialEasing.standardTime
              easing.bezierCurve: Dat.MaterialEasing.standard
              property: "opacity"
              target: expandedPane
            }
          }

          PropertyAction {
            property: "visible"
            target: expandedPane
          }
        }
      },
      // sometimes due to the will of kuru kuru this happens
      // so just make sure it isn't very jagged
      Transition {
        from: "COLLAPSED"
        reversible: true
        to: "FULLY_EXPANDED"

        NumberAnimation {
          duration: Dat.MaterialEasing.emphasizedTime
          easing.bezierCurve: Dat.MaterialEasing.emphasized
          properties: "height, opacity, width"
          target: notchRect
        }
      }
    ]

    // prolly make this a generic later
    MouseArea {
      id: notchArea

      property real prevY: 0
      readonly property real sensitivity: 5
      property bool tracing: false
      property real velocity: 0

      function revealOrCollapse() {
        if (!Dat.Config.data.notchHoverEnabled) {
          collapseTimer.stop();
          return;
        }

        if (Dat.Globals.recordingMenuOpen) {
          collapseTimer.stop();
          return;
        }

        // Avoid fighting the FULLY_EXPANDED to EXPANDED animation; this
        // handler runs both on hover changes and transition start/end.
        if (fExpToExpTS.running) {
          return;
        }

        if (notchArea.containsMouse) {
          collapseTimer.stop();
          if (Dat.Globals.notchState == "COLLAPSED") {
            Dat.Globals.notchState = "EXPANDED";
          }
        } else if (Dat.Globals.notchState == "FULLY_EXPANDED" || (Dat.Globals.notchState == "EXPANDED" && !Dat.Config.data.reservedShell)) {
          collapseTimer.start();
        }
      }

      anchors.fill: parent
      hoverEnabled: Dat.Config.data.notchHoverEnabled

      Timer {
        id: collapseTimer

        interval: 1000
        onTriggered: {
          if (Dat.Config.data.notchHoverEnabled && !notchArea.containsMouse) {
            if (Dat.Config.data.reservedShell && Dat.Globals.notchState == "FULLY_EXPANDED") {
              Dat.Globals.notchState = "EXPANDED";
            } else if (!Dat.Config.data.reservedShell && (Dat.Globals.notchState == "FULLY_EXPANDED" || Dat.Globals.notchState == "EXPANDED")) {
              Dat.Globals.notchState = "COLLAPSED";
            }
          }
        }
      }

      Connections {
        target: Dat.Config.data

        function onNotchHoverEnabledChanged() {
          if (Dat.Config.data.notchHoverEnabled) {
            notchArea.revealOrCollapse();
          } else {
            collapseTimer.stop();
          }
        }
      }

      Component.onCompleted: fExpToExpTS.runningChanged.connect(notchArea.revealOrCollapse)
      onContainsMouseChanged: {
        Dat.Globals.notchHovered = notchArea.containsMouse;
        notchArea.revealOrCollapse();
      }
      onPositionChanged: mevent => {
        if (!tracing) {
          return;
        }
        notchArea.velocity = notchArea.prevY - mevent.y;
        notchArea.prevY = mevent.y;

        // swipe down behaviour
        if (velocity < -notchArea.sensitivity) {
          Dat.Globals.notchState = "FULLY_EXPANDED";
          notchArea.tracing = false;
          notchArea.velocity = 0;
        }

        // swipe up behaviour
        if (velocity > notchArea.sensitivity) {
          Dat.Globals.notchState = "EXPANDED";
          notchArea.tracing = false;
          notchArea.velocity = 0;
        }
      }
      onPressed: mevent => {
        notchArea.tracing = true;
        notchArea.prevY = mevent.y;
        notchArea.velocity = 0;
      }
      onReleased: mevent => {
        notchArea.tracing = false;
        notchArea.velocity = 0;
      }

      ColumnLayout {
        anchors.centerIn: parent
        anchors.fill: parent
        spacing: 0

        Con.TopBar {
          id: topBar

          Layout.alignment: Qt.AlignTop
          Layout.fillWidth: true
          Layout.maximumHeight: notchRect.expandedHeight
          outputName: notch.screen.name
          // makes collapse animation look a tiny bit neater
          Layout.minimumHeight: notchRect.expandedHeight - 10
        }

        Con.Primary {
          id: expandedPane

          Layout.fillHeight: true
          Layout.fillWidth: true
        }
      }
    }
  }

  Rectangle {
    id: notificationRect

    readonly property int baseHeight: 0
    readonly property int baseWidth: 0
    // readonly property int fullHeight: 300
    readonly property int fullWidth: 500
    readonly property int popupHeight: 100
    readonly property int popupWidth: 430

    anchors.horizontalCenter: notchRect.horizontalCenter
    anchors.top: notchRect.bottom
    anchors.topMargin: 10
    color: Dat.Colors.current.surface
    radius: 20
    state: Dat.Globals.notifState == "POPUP" && (!popupRect.currentNotif || popupRect.closed)
      ? "HIDDEN"
      : Dat.Globals.notifState

    states: [
      State {
        name: "HIDDEN"

        PropertyChanges {
          inboxRect.opacity: 0
          inboxRect.visible: false
          notificationRect.color: "transparent"
          notificationRect.implicitHeight: 0
          notificationRect.implicitWidth: 0
          notificationRect.visible: false
          popupRect.opacity: 0
          popupRect.visible: false
        }
      },
      State {
        name: "POPUP"

        PropertyChanges {
          inboxRect.opacity: 0
          inboxRect.visible: false
          notificationRect.color: Dat.Colors.current.surface_container
          notificationRect.implicitHeight: notificationRect.popupHeight
          notificationRect.implicitWidth: notificationRect.popupWidth
          notificationRect.visible: true
          popupRect.opacity: 1
          popupRect.visible: true
        }
      },
      State {
        name: "INBOX"

        PropertyChanges {
          inboxRect.opacity: 1
          inboxRect.visible: true
          notificationRect.color: "transparent"
          notificationRect.implicitHeight: inboxRect.list.height
          notificationRect.implicitWidth: notificationRect.fullWidth
          notificationRect.visible: true
          popupRect.opacity: 0
          popupRect.visible: false
        }
      }
    ]
    transitions: [
      Transition {
        from: "HIDDEN"
        to: "INBOX"

        SequentialAnimation {
          PropertyAction {
            properties: "visible, implicitWidth"
            targets: [inboxRect, notificationRect]
          }

          ParallelAnimation {
            ColorAnimation {
              duration: Dat.MaterialEasing.standardAccelTime
              easing.bezierCurve: Dat.MaterialEasing.standard
              property: "color"
              target: notificationRect
            }

            NumberAnimation {
              duration: Dat.MaterialEasing.standardAccelTime
              easing.bezierCurve: Dat.MaterialEasing.standardAccel
              property: "implicitHeight"
              target: notificationRect
            }

            NumberAnimation {
              duration: Dat.MaterialEasing.standardAccelTime
              easing.bezierCurve: Dat.MaterialEasing.standardAccel
              property: "opacity"
              target: inboxRect
            }
          }

        }
      },
      Transition {
        from: "INBOX"
        to: "HIDDEN"

        SequentialAnimation {
          ParallelAnimation {
            ColorAnimation {
              duration: Dat.MaterialEasing.standardAccelTime * 3
              easing.bezierCurve: Dat.MaterialEasing.standard
              property: "color"
              target: notificationRect
            }

            NumberAnimation {
              duration: Dat.MaterialEasing.standardAccelTime
              easing.bezierCurve: Dat.MaterialEasing.standardAccel
              property: "implicitHeight"
              target: notificationRect
            }

            NumberAnimation {
              duration: Dat.MaterialEasing.standardAccelTime
              easing.bezierCurve: Dat.MaterialEasing.standardAccel
              property: "opacity"
              target: inboxRect
            }
          }

          PropertyAction {
            properties: "visible, implicitWidth"
            targets: [inboxRect, notificationRect]
          }
        }
      },
      Transition {
        from: "POPUP"
        to: "INBOX"

        ParallelAnimation {
          ColorAnimation {
            duration: Dat.MaterialEasing.emphasizedTime
            easing.bezierCurve: Dat.MaterialEasing.emphasized
            property: "color"
            target: notificationRect
          }

          NumberAnimation {
            duration: Dat.MaterialEasing.emphasizedTime
            easing.bezierCurve: Dat.MaterialEasing.emphasized
            properties: "implicitWidth, implicitHeight"
            target: notificationRect
          }

          PropertyAction {
            property: "opacity"
            target: popupRect
          }

          NumberAnimation {
            duration: Dat.MaterialEasing.emphasizedTime
            easing.bezierCurve: Dat.MaterialEasing.emphasized
            property: "opacity"
            target: inboxRect
          }

          PropertyAction {
            property: "visible"
            targets: [popupRect, inboxRect]
          }
        }
      },
      Transition {
        from: "INBOX"
        to: "POPUP"

        ParallelAnimation {
          ColorAnimation {
            // take a lil bit longer to animate this to smoothen the overal effect
            duration: Dat.MaterialEasing.emphasizedTime * 1.5
            easing.bezierCurve: Dat.MaterialEasing.emphasized
            property: "color"
            target: notificationRect
          }

          NumberAnimation {
            duration: Dat.MaterialEasing.emphasizedTime
            easing.bezierCurve: Dat.MaterialEasing.emphasized
            properties: "implicitWidth, implicitHeight"
            target: notificationRect
          }

          SequentialAnimation {
            NumberAnimation {
              duration: Dat.MaterialEasing.emphasizedTime / 2
              easing.bezierCurve: Dat.MaterialEasing.emphasized
              property: "opacity"
              target: inboxRect
            }

            PropertyAction {
              property: "visible"
              targets: [popupRect, inboxRect]
            }

            NumberAnimation {
              duration: Dat.MaterialEasing.emphasizedTime / 2
              easing.bezierCurve: Dat.MaterialEasing.emphasized
              property: "opacity"
              target: popupRect
            }
          }
        }
      },
      Transition {
        from: "HIDDEN"
        to: "POPUP"

        SequentialAnimation {
          PropertyAction {
            property: "visible"
            targets: [popupRect, notificationRect]
          }

          ParallelAnimation {
            ColorAnimation {
              duration: Dat.MaterialEasing.standardAccelTime
              easing.bezierCurve: Dat.MaterialEasing.standard
              property: "color"
              target: notificationRect
            }

            NumberAnimation {
              duration: Dat.MaterialEasing.standardAccelTime
              easing.bezierCurve: Dat.MaterialEasing.standardAccel
              properties: "implicitWidth, implicitHeight"
              target: notificationRect
            }

            NumberAnimation {
              duration: Dat.MaterialEasing.standardAccelTime
              easing.bezierCurve: Dat.MaterialEasing.standardAccel
              properties: "opacity"
              target: popupRect
            }
          }
        }
      },
      Transition {
        from: "POPUP"
        to: "HIDDEN"

        SequentialAnimation {
          ParallelAnimation {
            ColorAnimation {
              duration: Dat.MaterialEasing.standardAccelTime
              easing.bezierCurve: Dat.MaterialEasing.standard
              property: "color"
              target: notificationRect
            }

            NumberAnimation {
              duration: Dat.MaterialEasing.standardAccelTime
              easing.bezierCurve: Dat.MaterialEasing.standardAccel
              properties: "implicitWidth, implicitHeight"
              target: notificationRect
            }

            NumberAnimation {
              duration: Dat.MaterialEasing.standardAccelTime
              easing.bezierCurve: Dat.MaterialEasing.standardAccel
              properties: "opacity"
              target: popupRect
            }
          }

          PropertyAction {
            property: "visible"
            targets: [popupRect, notificationRect]
          }
        }
      }
    ]

    Component.onCompleted: {
      Dat.Globals.notchStateChanged.connect(() => {
        switch (Dat.Globals.notchState) {
        case "FULLY_EXPANDED":
          Dat.Globals.notifState = "INBOX";
          break;
        default:
          Dat.Globals.notifState = (!popupRect?.closed ?? false) ? "POPUP" : "HIDDEN";
          break;
        }
      });
    }

    ColumnLayout {
      anchors.fill: parent

      Con.Popup {
        id: popupRect

        Layout.fillHeight: true
        Layout.fillWidth: true
      }

      Con.Inbox {
        id: inboxRect

        Layout.fillHeight: true
        Layout.fillWidth: true
        screen: notch.screen
      }
    }
  }

  Rectangle {
    id: recordingMenu

    readonly property point recordingButtonBottom: topBar.recordingButton.mapToItem(notchRect, 0, topBar.recordingButton.height)
    readonly property var actions: [
      {
        label: "Stream",
        requestType: "StartStream"
      },
      {
        label: "Record",
        requestType: "StartRecord"
      },
      {
        label: "Open OBS",
        command: ["obs"]
      }
    ]

    border.color: Dat.Colors.current.outline
    border.width: 1
    color: Dat.Colors.current.surface_container
    height: 138
    radius: 12
    visible: Dat.Globals.recordingMenuOpen
    width: 140
    x: Math.max(8, Math.min(notch.width - width - 8, notchRect.x + recordingButtonBottom.x))
    y: notchRect.y + recordingButtonBottom.y + 4
    z: 10

    onVisibleChanged: {
      if (!visible) {
        Qt.callLater(notchArea.revealOrCollapse);
      }
    }

    ColumnLayout {
      anchors.fill: parent
      anchors.margins: 8
      spacing: 4

      Text {
        Layout.leftMargin: 6
        Layout.preferredHeight: 24
        color: Dat.Colors.current.on_surface
        font.family: Dat.Config.data.fontFamily
        font.pointSize: 10
        text: "Capture"
        verticalAlignment: Text.AlignVCenter
      }

      Repeater {
        model: recordingMenu.actions

        delegate: Rectangle {
          required property var modelData

          Layout.fillWidth: true
          Layout.preferredHeight: 28
          color: actionArea.containsMouse ? Dat.Colors.current.surface_container_high : "transparent"
          radius: 7

          Text {
            anchors.fill: parent
            anchors.leftMargin: 8
            color: Dat.Colors.current.on_surface
            font.family: Dat.Config.data.fontFamily
            font.pointSize: 10
            text: modelData.label
            verticalAlignment: Text.AlignVCenter
          }

          MouseArea {
            id: actionArea

            anchors.fill: parent
            hoverEnabled: true

            onClicked: {
              if (modelData.requestType) {
                Dat.Globals.sendObsRequest(modelData.requestType);
              } else {
                Quickshell.execDetached(modelData.command);
              }
              Dat.Globals.recordingMenuOpen = false;
            }
          }
        }
      }
    }
  }
}
