import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import qs.Data as Dat
import qs.Generics as Gen

ColumnLayout {
  spacing: 10

  RowLayout {
    Layout.fillWidth: true

    Text {
      Layout.fillWidth: true
      color: Dat.Colors.current.on_surface
      text: "Display brightness"
    }

    Text {
      color: Dat.Colors.current.primary
      text: `${Dat.Brightness.percent}%`
    }
  }

  Slider {
    Layout.fillWidth: true
    from: 1
    stepSize: 1
    to: 100
    value: Dat.Brightness.percent

    onPressedChanged: {
      if (!pressed) {
        Dat.Brightness.setPercent(value);
      }
    }
  }

  Text {
    Layout.fillWidth: true
    color: Dat.Colors.current.error
    elide: Text.ElideRight
    text: Dat.Brightness.errorMessage
      || (Dat.Brightness.ready ? "" : "Install brightnessctl and grant backlight access.")
    visible: text.length > 0
  }

  Gen.TweakToggle {
    Layout.fillWidth: true
    active: Dat.Config.data.displayEyeMode
    text: "Eye comfort"

    onClicked: () => Dat.Display.setEyeMode(!Dat.Config.data.displayEyeMode)
  }

  RowLayout {
    Layout.fillWidth: true

    Text {
      Layout.fillWidth: true
      color: Dat.Colors.current.on_surface
      text: "Color temperature"
    }

    Text {
      color: Dat.Colors.current.primary
      text: `${Dat.Config.data.displayTemperature} K`
    }
  }

  Slider {
    id: temperatureSlider

    LayoutMirroring.enabled: true
    LayoutMirroring.childrenInherit: true
    Layout.fillWidth: true
    from: 2500
    stepSize: 100
    to: 6500
    value: Dat.Config.data.displayTemperature

    background: Rectangle {
      x: temperatureSlider.leftPadding
      y: temperatureSlider.topPadding + temperatureSlider.availableHeight / 2 - height / 2
      implicitWidth: 200
      implicitHeight: 6
      width: temperatureSlider.availableWidth
      height: implicitHeight
      radius: height / 2

      gradient: Gradient {
        orientation: Gradient.Horizontal
        GradientStop { position: 0.0; color: "#64B5F6" }
        GradientStop { position: 0.5; color: "#FFD180" }
        GradientStop { position: 1.0; color: "#FF7043" }
      }
    }

    onPressedChanged: {
      if (!pressed) {
        Dat.Display.setTemperature(value);
      }
    }
  }

  Text {
    Layout.fillWidth: true
    color: Dat.Colors.current.error
    elide: Text.ElideRight
    text: Dat.Display.errorMessage
    visible: text.length > 0
  }
}
