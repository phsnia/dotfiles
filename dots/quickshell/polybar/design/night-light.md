# Design: night light widget

## Goal
Change the screen color temperature from the bar.

## Current state
- `gammastep` is installed and not running.
- Its config uses `adjustment-method=wayland`, which does not apply to i3, so the widget passes `-m randr`.

## Behavior
- Label: `4000K` when on, `OFF` when at normal color.
- Scroll up: cooler (+250K). Scroll down: warmer (-250K). Range 2500K to 6500K.
- Scrolling while `OFF` starts from 6500K, so the first notch down gives 6250K.
- Right click: toggle between off and the last temperature (4000K at first).
- Apply with `gammastep -m randr -P -O <temp>`; reset with `gammastep -m randr -x`.
- 6500K counts as off.

## Limits
- Manual only, no sunrise or sunset schedule.
- The temperature is saved to `~/.local/state/quickshell-polybar/config.json` (`nightTemperature`) and reapplied when the bar starts, so it survives logout.
- After login the color returns once the bar has loaded.

## Changes
1. `Data/NightLight.qml`: singleton holding the temperature and running gammastep.
2. `Widgets/NightLightStatus.qml`: label, wheel and right click.
3. `Containers/TopBar.qml`: place it left of `InputMethodStatus`.

## Check
- Each command changes and restores the screen color.
- The label follows the state.
- The bar log shows no new warnings.
