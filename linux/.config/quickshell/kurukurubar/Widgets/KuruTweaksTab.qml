import QtQuick
import QtQuick.Dialogs
import QtQuick.Layouts
import Quickshell

import qs.Generics as Gen
import qs.Data as Dat

Rectangle {
  color: Dat.Colors.current.surface_container_high
  radius: 20

  Flickable {
    id: flickableRoot

    anchors.fill: parent
    anchors.margins: 10
    clip: true
    contentHeight: coL.height

    ColumnLayout {
      id: coL

      width: flickableRoot.width

      Gen.TweakToggle {
        Layout.fillWidth: true
        active: Dat.Config.data.reservedShell
        text: "Exclusive Shell"

        onClicked: () => Dat.Config.data.reservedShell = !Dat.Config.data.reservedShell
      }

      Gen.TweakToggle {
        Layout.fillWidth: true
        active: Dat.Config.data.notchHoverEnabled
        text: "Notch Hover"

        onClicked: () => Dat.Config.data.notchHoverEnabled = !Dat.Config.data.notchHoverEnabled
      }

      Gen.TweakToggle {
        Layout.fillWidth: true
        active: Dat.Config.data.mousePsystem
        text: "Mouse Particles"

        onClicked: () => Dat.Config.data.mousePsystem = !Dat.Config.data.mousePsystem
      }

      Gen.TweakToggle {
        Layout.fillWidth: true
        active: Dat.Config.data.setWallpaper
        text: "Set Wallpaper"

        onClicked: () => Dat.Config.data.setWallpaper = !Dat.Config.data.setWallpaper
      }

      Rectangle {
        Layout.fillWidth: true
        color: Dat.Colors.current.surface_container
        implicitHeight: 28
        radius: 10

        Text {
          anchors.centerIn: parent
          color: Dat.Colors.current.on_surface
          text: "Choose Wallpaper…"
        }

        MouseArea {
          anchors.fill: parent

          onClicked: wallDialog.open()
        }
      }

      Gen.TweakToggle {
        Layout.fillWidth: true
        active: Dat.Config.data.wallFgLayer
        text: "Fg Layer Extraction"

        onClicked: () => Dat.Config.data.wallFgLayer = !Dat.Config.data.wallFgLayer
      }

      Item {
        Layout.fillWidth: true
        implicitHeight: 25

        Text {
          anchors.centerIn: parent
          color: Dat.Colors.current.on_surface
          text: "kurukurubar <3"
        }
      }
    }
  }

  FileDialog {
    id: wallDialog

    currentFolder: "file://" + Quickshell.env("HOME") + "/dotfiles/imgs"
    nameFilters: ["Images (*.jpg *.jpeg *.png *.webp *.bmp)"]
    title: "Choose Wallpaper"

    onAccepted: Dat.Config.data.wallSrc = selectedFile
  }
}
