import QtQuick
import qs.Data as Dat
import qs.Generics as Gen

Gen.BarText {
  width: Dat.Theme.windowTitleWidth
  color: Dat.Theme.occupied
  elide: Text.ElideRight
  text: Dat.ActiveWindow.title
}
