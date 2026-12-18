# Design: right click on network opens settings

## Goal
Right clicking the network label in the bar opens a window to manage connections.

## Current state
- `Widgets/NetworkStatus.qml` only shows `Data/Network.label`; it has no mouse handling.
- NetworkManager is active. `nmtui` and `alacritty` are installed; `nm-connection-editor` is not.

## Choice
| Option | For | Against |
| --- | --- | --- |
| `nmtui` in alacritty (chosen) | Already installed, covers Wi-Fi and connection editing | Terminal UI |
| `nm-connection-editor` | Graphical | New package; no Wi-Fi scan list |
| Own QML panel | Matches the bar | Much more code, including password entry |

## Behavior
- Right click runs `alacritty --class nmtui -e nmtui`, detached, so reloading the bar doesn't close it.
- Left click does nothing.
- Each right click opens a new window; no single-instance handling.
- The window floats and is centered, using an i3 rule:
  `for_window [class="nmtui"] floating enable, move position center`

## Changes
1. `Widgets/NetworkStatus.qml`: add a `MouseArea` accepting `Qt.RightButton` that calls `Quickshell.execDetached`.
2. `~/.config/i3/config`: add the rule above, then `i3-msg reload`.

## Check
- Right click opens a floating, centered `nmtui`.
- The label still updates after switching network.
- The bar log shows no new warnings.
