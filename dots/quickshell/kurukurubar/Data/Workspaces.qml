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
  property var workspacesByOutput: ({})

  function refreshSwayWorkspace() {
    if (!root.isMango) {
      if (swayWorkspaceSnapshot.running) {
        swayWorkspaceSnapshot.refreshPending = true;
      } else {
        swayWorkspaceSnapshot.running = true;
      }
    }
  }

  function workspaceForOutput(outputName: string): int {
    return root.workspacesByOutput[outputName] ?? root.currentWorkspace;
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
          if (event.change !== "empty" && event.current) {
            root.currentWorkspace = event.current.num;
          }
          root.refreshSwayWorkspace();
        } catch (e) {
          // malformed/partial line, ignore
        }
      }
    }
  }

  Process {
    command: ["swaymsg", "-t", "subscribe", "-m", "[\"window\"]"]
    running: !root.isMango

    stdout: SplitParser {
      onRead: line => {
        try {
          if (JSON.parse(line).change === "focus") {
            root.refreshSwayWorkspace();
          }
        } catch (e) {
          // malformed/partial line, ignore
        }
      }
    }
  }

  Process {
    command: ["swaymsg", "-t", "subscribe", "-m", "[\"output\"]"]
    running: !root.isMango

    stdout: SplitParser {
      onRead: line => root.refreshSwayWorkspace()
    }
  }

  Process {
    id: swayWorkspaceSnapshot

    property bool refreshPending: false

    command: ["swaymsg", "-t", "get_workspaces"]
    running: false

    onExited: (exitCode, exitStatus) => {
      if (refreshPending) {
        refreshPending = false;
        swayWorkspaceSnapshot.running = true;
      }
    }

    stdout: StdioCollector {
      waitForEnd: true

      onStreamFinished: {
        try {
          const workspaces = JSON.parse(text);
          const byOutput = {};
          const focused = workspaces.find(workspace => workspace.focused);
          for (const workspace of workspaces) {
            if (workspace.visible && workspace.output) {
              byOutput[workspace.output] = workspace.num;
            }
          }

          root.workspacesByOutput = byOutput;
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
