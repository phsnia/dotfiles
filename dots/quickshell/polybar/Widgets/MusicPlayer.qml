import QtQuick
import qs.Data as Dat
import qs.Generics as Gen

Row {
  spacing: 4
  visible: Dat.Player.track !== ""

  Gen.MediaControls { buttonHeight: Dat.Theme.barHeight }

  Item {
    id: titleBox
    width: Dat.Theme.titleWidth
    height: Dat.Theme.barHeight
    clip: true

    Gen.BarText {
      id: titleText
      text: Dat.Player.track
      onTextChanged: x = 0
    }

    Timer {
      interval: 60
      repeat: true
      running: Dat.Player.playing && titleText.implicitWidth > titleBox.width
      onTriggered: {
        titleText.x -= 1
        if (titleText.x < -titleText.implicitWidth)
          titleText.x = titleBox.width
      }
    }
  }
}
