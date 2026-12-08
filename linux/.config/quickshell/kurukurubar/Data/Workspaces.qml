pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Current workspace/tag number for whichever compositor is running.
Singleton {
  id: root

  readonly property bool isMango: (Quickshell.env("XDG_CURRENT_DESKTOP") || "").includes("mango")
  readonly property string compositorName: isMango ? "Mango" : "Sway"

  property int currentWorkspace: 0

  function refreshSwayWorkspace() {
    if (!root.isMango) {
      swayWorkspaceSnapshot.running = true;
    }
  }

  Component.onCompleted: refreshSwayWorkspace()

  // mango: all-tags is emitted on tag switches (focusing-client is not)
  Process {
    command: ["mmsg", "watch", "all-tags"]
    running: root.isMango

    stdout: SplitParser {
      onRead: line => {
        try {
          const tags = JSON.parse(line).all_tags?.[0]?.tags ?? [];
          const active = tags.find(tag => tag.is_active);
          if (active) {
            root.currentWorkspace = active.index;
          }
        } catch (e) {
          // malformed/partial line, ignore
        }
      }
    }
  }

  // sway/i3: workspace events, including the initial "init"
  Process {
    command: ["swaymsg", "-t", "subscribe", "-m", "[\"workspace\"]"]
    running: !root.isMango

    stdout: SplitParser {
      onRead: line => {
        try {
          const event = JSON.parse(line);
          // "empty" fires for the workspace being destroyed after switching away,
          // and would overwrite the new focused workspace number.
          if (event.change !== "empty" && event.current) {
            root.currentWorkspace = event.current.num;
          }
        } catch (e) {
          // malformed/partial line, ignore
        }
      }
    }
  }

  // sway doesn't emit an initial workspace event on subscribe; read it once.
  Process {
    id: swayWorkspaceSnapshot

    command: ["swaymsg", "-t", "get_workspaces"]
    running: false

    stdout: StdioCollector {
      waitForEnd: true

      onStreamFinished: {
        try {
          const focused = JSON.parse(text).find(workspace => workspace.focused);
          if (focused) {
            root.currentWorkspace = focused.num;
          }
        } catch (e) {
          // malformed output, ignore
        }
      }
    }
  }

  function setCurrentTag(tag: int) {
    if (isMango) {
      Quickshell.execDetached(["mmsg", "dispatch", `view,${tag}`]);
    } else {
      Quickshell.execDetached(["swaymsg", "workspace", String(tag)]);
    }
  }
}
