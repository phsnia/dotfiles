pragma Singleton
import QtQuick
import Quickshell
import Qt.labs.platform

Singleton {
  id: root

  // refer https://doc.qt.io/qt-6/qstandardpaths.html#StandardLocation-enum
  // god fucking knows how soramane found this
  readonly property url cache: `${StandardPaths.standardLocations(StandardPaths.GenericCacheLocation)[0]}/kurukurubar`
  readonly property url config: `${StandardPaths.standardLocations(StandardPaths.GenericConfigLocation)[0]}/quickshell/kurukurubar`
  // Mutable per-machine state (config.json) lives outside the dotfiles repo.
  readonly property url state: `${StandardPaths.standardLocations(StandardPaths.GenericStateLocation)[0]}/kurukurubar`
  readonly property url assets: Qt.resolvedUrl("../Assets/")

  function urlToPath(url: url): string {
    return url.toString().replace("file://", "");
  }
}
