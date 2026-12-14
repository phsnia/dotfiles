# Kuru Kuru Bar: Architecture and Component API

This document describes the QML architecture and the public-facing component
contracts in this fork. It follows the implementation in this directory;
internal IDs and inherited Qt Quick properties are not part of the API unless
listed below.

## Architecture

### Runtime entry points

- [`shell.qml`](shell.qml) is the bar entry point. It creates a scope for each
  Quickshell screen, conditionally loads wallpaper, reserved-shell, and mouse
  particle layers, and always creates the notch and lock screen.
- [`greeter.qml`](greeter.qml) is a separate greetd login shell. It uses
  Quickshell's greetd and Wayland session-lock services; it is not loaded by
  `shell.qml`.

### Layer and component tree

```text
shell.qml
├── per-screen Scope
│   ├── Layers.PseudoReserved       (config.reservedShell)
│   ├── Layers.Wallpaper            (config.setWallpaper)
│   ├── Layers.MouseParticles       (config.mousePsystem)
│   └── Layers.Notch
│       ├── Containers.TopBar
│       ├── Containers.Primary
│       │   ├── Widgets pages       (Home, Calendar, System, Music, Settings, Displays)
│       │   └── Containers.KuruKuru
│       └── notification surface
│           ├── Containers.Popup
│           └── Containers.Inbox
└── Layers.LockScreen
    └── Containers.LockScreenSurface
```

`Layers.Notch` is a Wayland layer shell attached to each screen. It owns the
bar's collapsed/expanded/full-panel layout and notification surface.
`Containers.TopBar` contains workspace, media, clock, audio, battery, network,
and brightness indicators. `Containers.Primary` combines the swipeable pages
with the Kuru Kuru interaction.

`Containers.CentralSwipable` hosts the six pages in this order: Home, Calendar,
System, Music, Settings, Displays. `Data.Globals.swipeIndex` synchronizes its
current page. Settings has its own Power, Audio, Network, and Kuru tabs,
selected through `Data.Globals.settingsTabIndex`.

### Code organization

| Directory | Responsibility |
| --- | --- |
| `Layers/` | Per-screen shell surfaces and lock-screen orchestration. |
| `Containers/` | Layout, navigation, notification presentation, and lock-screen UI. |
| `Widgets/` | Bar indicators and feature views composed by the containers. |
| `Generics/` | Reusable visual controls and notification/audio primitives. |
| `Data/` | QML singletons for configuration, shared UI state, system services, and helpers. |
| `scripts/` | External processes used by QML, including foreground extraction and session discovery. |
| `Assets/` | Images and visual resources referenced by QML. |

### Component catalog

#### Layers

| Component | Role |
| --- | --- |
| `Layers.Notch` | Per-screen top layer shell; hosts the bar, expanded panel, and notification surface. |
| `Layers.LockScreen` | Creates the Wayland lock object and registers the `lockscreen` IPC target. |
| `Layers.MouseParticles` | Transparent per-screen layer that emits particles at the pointer while it moves. |
| `Layers.PseudoReserved` | Optional top layer shell using automatic exclusive-zone behavior. |
| `Layers.Wallpaper` | Per-screen wallpaper layer; loads the configured image and animates changes. |

#### Containers

| Component | Role |
| --- | --- |
| `Containers.TopBar` | Arranges workspace, media, clock, audio, network, battery, brightness, and recording controls. |
| `Containers.Primary` | Places the swipeable panel beside `Containers.KuruKuru`. |
| `Containers.CentralSwipable` | Hosts and navigates the six main pages. |
| `Containers.Popup` | Queues transient notification cards and manages their timeout. |
| `Containers.Inbox` | Lists tracked notifications for the expanded notch. |
| `Containers.LockScreenSurface` | Presents the wallpaper-backed PAM lock UI. |
| `Containers.KuruKuru` | Character animation, press/hold state machine, and speed-driven particle effect. |

#### Widgets

| Component | Role |
| --- | --- |
| `Widgets.HomeView` | Greeting panel, system-tray row, tray menus, and uptime. |
| `Widgets.GreeterWidget` | Home-page greeting and user avatar; falls back to the bundled face image. |
| `Widgets.TrayItem` | Activates a tray item or opens its menu. |
| `Widgets.TrayItemMenu` | Renders tray menu entries, check/radio states, and nested menus. |
| `Widgets.CalendarView` | Read-only calendar highlighting the current day. |
| `Widgets.SystemView` | Resource/battery status, workspace grid, and session actions. |
| `Widgets.SessionDots` | Poweroff, reboot, and suspend shortcuts. |
| `Widgets.MusicView` | MPRIS player carousel and YouTube Music search overlay. |
| `Widgets.MprisItem` | Track card with play/pause, previous/next, artwork, and playback animation. |
| `Widgets.MprisDot` | Media indicator that navigates to the Music page. |
| `Widgets.SettingsView` | Tab host for Power, Audio, Network, and Kuru settings. |
| `Widgets.PowerTab` | CPU/memory gauges, battery details, and power-profile control. |
| `Widgets.PowerInfo` | Battery capacity, charge/discharge time, and change rate. |
| `Widgets.AudioTab` | PipeWire node list using `Generics.AudioSlider`. |
| `Widgets.NetworkTab` | Ethernet status card, Wi-Fi toggle, network list, password entry, and connection actions. |
| `Widgets.KuruTweaksTab` | Toggles optional shell layers and wallpaper/foreground options. |
| `Widgets.DisplaysTab` | Sway output layout and configuration controls, hardware brightness, and Gammastep eye-mode/color-temperature controls. |
| `Widgets.WorkspacePill` | Per-output workspace/window indicator and workspace navigation shortcut. |
| `Widgets.TimePill` | Clock display and Calendar shortcut. |
| `Widgets.AudioSwiper` | Sink/source volume and mute controls; shortcut to Audio settings. |
| `Widgets.BatteryPill` | Battery state and power-profile indicator; shortcut to Power settings. |
| `Widgets.NetworkPill` | Active wired/Wi-Fi status, with a Wi-Fi on/off toggle. |
| `Widgets.BrightnessDot` | Brightness increase/decrease control. |
| `Widgets.RecordingDot` | Recording-state indicator and button; right-click opens Stream, Record, and OBS actions. |
| `Widgets.NotifDots` | Clear notifications, toggle DND, and toggle idle inhibition. |
| `Widgets.KuruParticleSystem` | Particle system driven by the Kuru Kuru speed. |
| `Widgets.Wallpaper` | Shared image wrapper for the configured wallpaper source. |

### State and data flow

QML components import these modules using aliases, commonly
`import qs.Data as Dat`, `import qs.Containers as Con`, and
`import qs.Widgets as Wid`.

- `Data.Config` reads and writes user settings in
  `~/.local/state/kurukurubar/config.json`; its `data` adapter is shared by the
  UI.
- `Data.Colors` exposes the active palette. Color files can be selected with
  `KURU_COLORS`; otherwise `~/.local/state/kurukurubar/colors.json` is used.
- `Data.Globals` holds cross-component navigation and presentation state,
  including notch state, notification state, and selected tabs.
- Other `Data` singletons wrap Quickshell services or system processes such as
  PipeWire, notifications, workspaces, recording, and session actions.
- `Widgets` consume these singletons and compose `Generics`; containers pass
  required inputs such as a `ShellScreen`, `PwNode`, or notification object.

The principal shared states are:

| Property | Values / purpose |
| --- | --- |
| `Data.Globals.notchState` | `COLLAPSED`, `EXPANDED`, `FULLY_EXPANDED`. |
| `Data.Globals.notifState` | `HIDDEN`, `POPUP`, `INBOX`. |
| `Data.Globals.swipeIndex` | Selected main page: 0 Home, 1 Calendar, 2 System, 3 Music, 4 Settings, 5 Displays. |
| `Data.Globals.settingsTabIndex` | Selected Settings tab: 0 Power, 1 Audio, 2 Network, 3 Kuru. |

## Interaction and behavior

### Notch and navigation

Each screen gets its own `Layers.Notch`. Its top `MouseArea` controls both
hover and drag gestures:

- When `notchHoverEnabled` is true (default), hovering the notch expands it to
  `EXPANDED`; leaving starts a one-second
  grace period. When exclusive-shell mode is off it then collapses fully; when
  on, a full panel returns to `EXPANDED`, keeping the top bar visible.
- Set `notchHoverEnabled` to false in
  `~/.local/state/kurukurubar/config.json` to disable hover-triggered
  expansion/collapse; drag gestures and the top-bar arrow remain available.
- Dragging down by more than the gesture threshold opens `FULLY_EXPANDED`.
  Dragging up returns to `EXPANDED`.
- The small arrow in the top bar toggles between `EXPANDED` and
  `FULLY_EXPANDED`. Expanding the notch does not itself change the selected
  page.
- `Data.Globals.notchState` is the shared source of truth; the notch animates
  its height and contents from that state. `notchScale` changes the sizing of
  selected UI elements, but does not change the state machine.

The six main pages are hosted by a horizontal `SwipeView`. The page dots in
`Containers.CentralSwipable` also select a page. Both paths synchronize the
selected index with `Data.Globals.swipeIndex`. Selecting a new main page by
clicking a status pill opens the full panel on that page; clicking the same
pill while already on its page closes the panel back to `EXPANDED`.

### Top-bar controls

`Containers.TopBar` composes the following controls:

| Control | Interaction |
| --- | --- |
| `Widgets.WorkspacePill` | Shows the workspace for its output. Click opens the System page; scrolling changes workspace number for that output. |
| `Widgets.MprisDot` | Click opens the Music page. It appears when an MPRIS player exists; its rotation follows playback activity. |
| Track title | Display-only summary of the active MPRIS track. |
| `Widgets.TimePill` | Click opens Calendar. |
| `Widgets.BatteryPill` | Click opens Settings → Power. Hovering switches the icon to the power-profile icon. The charge icon animates while charging and the notch is not collapsed. |
| `Widgets.AudioSwiper` | Horizontally switch between sink and source readouts. Click opens Settings → Audio; middle-click toggles mute for the displayed node; wheel adjusts its volume. |
| `Widgets.NetworkPill` | Shows the active connection: Ethernet while a cable has link, otherwise the connected Wi-Fi network with a signal-strength icon. Left-click toggles Wi-Fi, or opens Settings → Network when Ethernet is active; right-click always opens Settings → Network. |
| `Widgets.BrightnessDot` | Left-click / wheel down lowers brightness; right-click / wheel up raises it. |
| `Widgets.RecordingDot` | Left-click starts recording in the connected OBS instance, launching OBS if none is running; right-click opens capture actions. The dot follows OBS recording status. |

### Notifications

`Data.NotifServer` owns the Quickshell notification server. Incoming
notifications are marked tracked and exposed newest-first through its
`notifications` model.

1. `Containers.Popup` listens for new notifications and pushes a
   `Generics.NotificationPopup` onto a `StackView`. When DND is enabled the
   notification remains tracked, but the popup is not shown.
2. The popup closes after 3.5 seconds. Hovering it stops the close timer;
   leaving restarts it. Its actions invoke the notification's own actions.
3. Opening the full notch changes the notification surface to `INBOX`.
   Otherwise, a popup remains visible while it is open; after it closes the
   surface becomes `HIDDEN`.
4. `Containers.Inbox` displays tracked notifications up to 60% of the screen
   height. Middle-clicking or swiping a card far enough horizontally dismisses
   it. Action buttons invoke actions; Markdown links in the body are opened
   with `xdg-open`.
5. `Widgets.NotifDots` is part of the central Kuru panel. Its trash control
   dismisses all tracked notifications, its bell toggles DND, and its idle
   control toggles idle inhibition.

### Main pages

#### Home

`Widgets.HomeView` has a stack whose initial page is `GreeterWidget`, plus a
horizontal system-tray row and uptime. Selecting a tray icon with the left
button activates it. Right-clicking an item with a menu opens its menu; menu
entries either invoke the item or replace the menu contents with a submenu.
The stack is popped when the notch closes or the tray model changes.

#### Calendar

`Widgets.CalendarView` is a read-only `MonthGrid` based on `Data.Clock.date`.
It highlights today's date and fades dates belonging to adjacent months.

#### System

`Widgets.SystemView` shows CPU and memory usage, battery details when a battery
is present, a power-profile slider, a 1–9 workspace grid, and session actions.
Selecting a workspace dispatches through `Data.Workspaces.setCurrentTag`.
The session dots call `Data.SessionActions.poweroff()`, `reboot()`, or
`suspend()`.

`Data.Workspaces` selects its event source based on the desktop environment:
it watches `mmsg` for Mango, and subscribes to workspace, window, and output
events with `swaymsg` otherwise. Sway snapshots update the focused workspace
and each output's visible workspace, so each top-bar indicator shows the
workspace for its own display. Its dispatch method uses the corresponding
compositor command.

#### Music

`Widgets.MusicView` shows one `Widgets.MprisItem` per MPRIS player in a
vertically swipeable view. A player card displays track and artist metadata;
the lower part toggles playback, and the side buttons go to the previous or
next track. The disc rotates while the selected player is playing and the
Music page is fully open.

The search button opens an overlay. Submitting a non-empty query runs
`scripts/ytmusic search <query>`; JSON results populate the list. Selecting a
song or video starts playback through `mpv`. Selecting a playlist first runs
`scripts/ytmusic tracks <id>`, then plays the returned tracks. Escape or the
close button dismisses the overlay.

#### Settings

`Widgets.SettingsView` uses `Data.Globals.settingsTabIndex` to select one of
four panels:

- **Power:** shows CPU/memory gauges and battery information; the vertical
  slider updates `PowerProfiles.profile`.
- **Audio:** lists PipeWire audio nodes. Each `Generics.AudioSlider` changes
  the node volume; its device button selects the default sink or source.
- **Network:** shows an Ethernet card with cable/link state, link speed, and
  connect/disconnect actions. It enables Wi-Fi scanning when it finds a Wi-Fi
  device. The Wi-Fi
  switch toggles `Networking.wifiEnabled`. Selecting a connected network
  opens its details; selecting a known disconnected network connects it;
  selecting an unknown network opens a password prompt. The panel supports
  connect, disconnect, forget, password visibility, and connection-failure
  feedback. Right-clicking a known network opens a Forget action.
- **Kuru:** toggles exclusive-shell mode, notch hover, mouse particles,
  wallpaper display, and foreground extraction. The wallpaper chooser updates
  `wallSrc`.
- When Quickshell starts in Sway or Mango, the saved display temperature is
  reapplied if Eye comfort is enabled.

### Displays

The Displays page is a top-level page in the `CentralSwipable` sidebar. Its
Configure monitors button opens a separate dialog containing the Sway output
layout and controls for mode, refresh rate, scale, position, transform, and
enabled state. Output positions can be arranged by dragging the display cards;
changes remain drafts until Apply. Output changes apply to the current Sway
session and are not written to Sway's configuration file. After a successful
apply, a 10-second confirmation dialog offers to keep the settings; otherwise
the previous output configuration is restored. Disabling an output requires
confirmation and at least one display must remain enabled. Sway does not expose
a primary-display or mirror toggle through this page. The dialog's
buttons and form controls use reusable components under `Components/`. The
monitor and confirmation dialog input regions are included in the layer-shell
mask so their controls receive pointer events.

The page also adjusts hardware backlight brightness through `brightnessctl`
(requires backlight write permission), toggles Gammastep eye comfort, and sets
the active color temperature in Kelvin.

### Kuru Kuru interaction

`Containers.KuruKuru` is a press-and-hold interaction:

1. Pressing the character changes `kuruState` to `SPINNING`. A 50 ms timer
   increases `speed` by `0.1` each step.
2. Releasing changes the state to `DECAYING` if speed is above its baseline
   (`0.8`); otherwise it returns directly to `IDLE`. Decay subtracts `0.05`
   per step until the baseline is reached.
3. The current state drives the squish animation. Speed above `8` switches
   between the small and large character forms; it can switch again after
   speed falls below `7`.
4. Speed above `5` enables particles; they turn off below `1`.
5. Opening the full notch starts the character animation. It stops shortly
   after the notch leaves `FULLY_EXPANDED`.

The speech text changes on press/release. Its adjacent mute icon only
suppresses those text changes; it does not mute system audio.

Internally, the image `MouseArea` maps press/release to `press()` and
`release()`. The timer advances the state machine while it is active; the
resulting `speed` is passed to the animated images and particle system.
`form` selects which character image is visible, and `particles` controls the
particle-system `running` property. A `MultiEffect` mask clips the particles to
the panel shape. The panel listens for `Data.Globals.notchStateChanged` to
start playback when fully expanded and uses a 500 ms timer to stop after it
collapses.

### Wallpaper and optional layers

- `Layers.Wallpaper` is loaded when `Data.Config.data.setWallpaper` is true.
  When `wallSrc` changes, it loads the new image and wipes it across the
  screen after the image is ready.
- `Layers.PseudoReserved` is loaded when `reservedShell` is true and reserves
  a 28-pixel top layer area.
- `Layers.MouseParticles` is loaded when `mousePsystem` is true. Pointer
  movement emits particles briefly, then stops the emitter and particle
  system.
- Enabling `wallFgLayer` runs the foreground-extraction script for the
  configured wallpaper. The generated foreground is displayed over the
  wallpaper on the lock screen when generation is complete.

## Component API

Required properties must be supplied by the QML caller. Unless noted otherwise,
properties and functions below are declared on the component root.

### Containers and interaction

| Component | Public contract |
| --- | --- |
| `Layers.Notch` | Required `modelData: ShellScreen`; reads and updates `Data.Globals.notchState` and `.notifState`. |
| `Containers.Inbox` | Required `screen: ShellScreen`; `list` aliases the underlying `ListView`. |
| `Containers.Popup` | `closed: bool` (default `true`), `currentNotif`, `closeTimer` alias; `pushNotif(notification)` adds a notification unless DND is enabled. |
| `Containers.LockScreenSurface` | Required `lock: WlSessionLock`; `error`, `inputBuffer`, `maskedBuffer`, and `unlocking` control lock-screen input and status. |
| `Containers.KuruKuru` | `kuruState`, `form`, `speed`, `playing`, `particles`, and `formArmed`; `press()`, `release()`, and `step()` drive the spin state machine. |

### Reusable visual components

| Component | Public contract |
| --- | --- |
| `Generics.AudioSlider` | Required `node: PwNode`; optional `bgColor` and `fgColor`. The slider changes the node's audio volume. |
| `Generics.BarCode` | `variant: string` (default `"39"`), `withText: bool` (default `false`); otherwise inherits `Text`. |
| `Generics.CircularProgress` | `value` (fraction of the circle), `size`, `degreeLimit`, `lineWidth`, `primaryColor`, `secondaryColor`, `animationDuration`, and `animationCurve`. |
| `Generics.GradientText` | Required `text: Text`; optional `gradient` and `inverted`. The supplied `Text` is used as the effect mask. |
| `Generics.MatIcon` | Required `icon: string`; `fill` and `grad` configure the Material Symbols variable axes. |
| `Generics.MouseArea` | Inherits `MouseArea`; adds `clickOpacity`, `hoverOpacity`, `layerColor`, `layerOpacityAnimation`, `layerRadius`, and `layerRect` alias. |
| `Generics.Notification` | Required `notif: Notification`; displays an inbox notification and supports dismiss gestures/actions. |
| `Generics.NotificationPopup` | Required `notif: Notification`, `popup`, and `view: StackView`; displays a stack-managed notification popup. |
| `Generics.ToggleButton` | Required `active: bool`; configurable active/passive colors; `icon` and `mArea` aliases expose its icon and click area. |
| `Generics.TweakToggle` | Required `active: bool`, `text: string`, and `onClicked` callback. |

`Generics.MouseArea` overlays a rounded rectangle that changes opacity on
hover and press; its normal `MouseArea` signals remain available to callers.
`Generics.ToggleButton` animates its background, icon color, and icon fill
between active and passive states. `Generics.TweakToggle` displays a
check/close state and invokes the supplied callback on click.

These components use palette and motion defaults from `Data.Colors` and
`Data.MaterialEasing`; callers can override the explicitly listed properties.

### Feature component contracts

These are the public root properties and functions declared by the more
stateful feature components. Other widgets are composed from their parent
layout and do not declare a separate input API.

| Component | Public contract |
| --- | --- |
| `Widgets.CalendarView` | `index: int`, initialized from `SwipeView.index`. |
| `Widgets.SystemView` | `index: int` and `isCurrent: bool`, initialized from its SwipeView position/current-item state. |
| `Widgets.MusicView` | `busy`, `results`, `searching`, read-only `ytmusicBin`; `runSearch(query)`, `openResult(result)`, and `playFrom(result)`. |
| `Widgets.MprisItem` | Required `player: MprisPlayer`. |
| `Widgets.NetworkTab` | `state` (`IDLE`, `DETAIL`, `INPUT`, `CONNECTING`, `ERROR`), `selectedNetwork`, `errorMsg`, `ctxNetwork`, and `ctxPos`; state methods `goIdle()`, `selectConnected(net)`, `selectNew(net)`, `tryConnect()`, `onFailed()`, `doDisconnect()`, and `doForget()`. |
| `Widgets.PowerInfo` | `bat: UPowerDevice`, defaulting to `UPower.displayDevice`. |
| `Widgets.TrayItem` | Required `index`, `modelData: SystemTrayItem`, and `stackView`; `menu` is its nested `Widgets.TrayItemMenu`. |
| `Widgets.TrayItemMenu` | Required `trayMenu: QsMenuOpener`; selecting a parent entry replaces the opener with its submenu. |
| `Widgets.KuruParticleSystem` | Required `rateMultiplier: real`, supplied by `Containers.KuruKuru.speed`. |

### Data singleton API

Import as `Dat` with `import qs.Data as Dat`. The following are the shared
contracts used across the UI; service-specific Quickshell objects remain
available through their corresponding singleton properties.

| Singleton | Public API |
| --- | --- |
| `Data.Config` | `data` adapter, `fgGenProc`, `wallFg`; `data` contains font settings, wallpaper path, and feature toggles. IPC: `config.setWallpaper(path)`. |
| `Data.Colors` | `current`, `dark`, `light`; `withAlpha(color, alpha)`. |
| `Data.Globals` | Shared window/media properties and navigation state listed above, including `activeWindow`, `nowPlaying`, `notchHovered`, and `notchScale`. |
| `Data.Audio` | `sink`, `source`, `volume`, `muted`, `sinkVolume`, `sinkMuted`, `sinkIcon`, `sourceVolume`, `sourceMuted`, `sourceIcon`; `toggleMute(node)` and `wheelAction(event, node)`. |
| `Data.NotifServer` | `dndEnabled`, `notifCount`, `notifications`, and `server`; `clearNotifs()`. |
| `Data.Recording` | `running`; IPC: `record.start()`, `record.startArea(area)`, and `record.stop()`. |
| `Data.SessionActions` | `idleInhibited`; `poweroff()`, `reboot()`, `suspend()`, and `toggleIdle()`. |
| `Data.Workspaces` | `isMango`, `currentWorkspace`, `workspacesByOutput`; `workspaceForOutput(outputName)`, `refreshSwayWorkspace()`, and `setCurrentTag(tag)`. |
| `Data.Network` | `wifiDevice`, `wiredDevice`, `wiredNetwork`, `wiredLink`, `wiredConnected`, `wiredState`, `wiredSpeed`, `activeWifi`, `kind`, `label`, `icon`, `detail`, `wiredSpeedLabel`. Wired wins over Wi-Fi while a cable has link. |
| `Data.Paths` | `config`, `cache`, `assets`; `urlToPath(url)`. |
| `Data.Displays` | `outputs`, `selectedOutputName`, `selectedOutput`, `applying`, `errorMessage`; `refresh()`, `selectOutput(name)`, and `applyOutput(...)` manage Sway outputs. |
| `Data.Display` | `errorMessage`; `setEyeMode(enabled)` and `setTemperature(temperature)` control Gammastep. |
| `Data.Brightness` | `percent`, `errorMessage`; `refresh()`, `setPercent(percent)`, `decrease()`, and `increase()` use `brightnessctl` for the hardware backlight. |
| `Data.Clock` | `date` alias to the system clock date. |
| `Data.Resources` | `cpu` and `mem` aliases; `uptime`. |
| `Data.MaterialEasing` | Read-only standard/emphasized animation curves and their duration values. |

`Data.Colors.current` currently resolves to the dark palette in the source;
`dark` and `light` are both exposed for direct use. Config and color adapters
watch their files for changes and write adapter updates back to disk.

`Data.Config.data` currently defines `fontFamily`, `fontIcon`, `fontNerd`,
`mousePsystem`, `notchHoverEnabled`, `reservedShell`, `setWallpaper`, `wallFgLayer`, `wallSrc`,
`displayEyeMode`, and `displayTemperature`.
Its persisted defaults live in the source; settings are loaded from the
`quickshell/kurukurubar` config directory.

`Data.SessionActions.toggleIdle()` starts or stops the user
`hypridle.service` and updates the persisted idle-inhibition flag.
`suspend()` requests a session lock before asking systemd to suspend.
`Data.Recording` delegates its IPC operations to the `gpurecording` command.

## Quickshell IPC

The following handlers are registered by this project and can be called with
`quickshell ipc call <target> <function> [arguments]`:

| Target | Function | Effect |
| --- | --- | --- |
| `config` | `setWallpaper <path>` | Updates the configured wallpaper path. |
| `lockscreen` | `lock` / `unlock` | Locks the session or releases the lock surface. |
| `record` | `start` / `startArea <area>` / `stop` | Controls screen recording. |

## Lock screen and greeter flows

### Session lock

Calling `quickshell ipc call lockscreen lock` stores the current notch state,
collapses the notch, then locks the Wayland session after a short delay.
`Layers.LockScreen` restores the saved notch state when the session-lock
surface changes its locked state. Calling `quickshell ipc call lockscreen
unlock` releases that lock.

`Containers.LockScreenSurface` uses a Quickshell `PamContext`:

1. Keyboard input is accumulated in `inputBuffer`; `maskedBuffer` displays a
   random character for each entered character. Backspace removes one
   character; Ctrl+Backspace clears the input.
2. Enter or the login control starts PAM authentication. When PAM requests a
   response, the input buffer is sent and cleared.
3. PAM success starts an unlock animation and releases the session lock after
   the animation. Failure shows the error color briefly. If PAM reports a
   fingerprint prompt, a fingerprint indicator is shown and reacts to failure
   messages.
4. The suspend control calls `Data.SessionActions.suspend()`.

The wallpaper and optional generated foreground are layered behind the input.
The wallpaper blurs while locked and clears its blur as authentication
succeeds.

### Greeter

`greeter.qml` is the standalone greetd session selector, not part of the bar's
lock-screen PAM flow. It reads optional preferences and settings from
`KURU_DM_INSTANTAUTH`, `KURU_DM_PREF_SES`, `KURU_DM_PREF_USR`,
`KURU_DM_SESSIONS`, and `KURU_DM_WALLPATH`.

- A process reads local home users from `/etc/passwd`; another invokes
  `scripts/session.sh` to enumerate sessions. Clicking the user or session
  barcode cycles the corresponding list.
- Password keys are stored in a private input buffer while the display buffer
  receives random mask characters. Enter or clicking the lock starts
  `Greetd.createSession` for the selected user.
- Greetd authentication responses are answered with the buffered password.
  On readiness, the lock surface is released and the selected session command
  is launched.
- The power and restart controls call the corresponding session actions.
  `KURU_DM_INSTANTAUTH` opts into starting authentication when user/session
  discovery completes.

## Adding or changing components

1. Put shared visual controls in `Generics/`; feature-specific UI belongs in
   `Widgets/`.
2. Keep cross-view state in an existing `Data` singleton rather than coupling
   sibling widgets directly.
3. Give a component an explicit `required property` for each caller-provided
   dependency, and document that property in this API section.
4. Keep screen-specific surfaces in `Layers/` and compose them through
   `Containers/`.
5. When changing a component's root properties, functions, singleton state, or
   IPC handlers, update the matching API entry here.
