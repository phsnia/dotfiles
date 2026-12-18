# Features

## Simple notch
    - [x] Components/Notch.qml: centered pill hanging from the top edge (rounded bottom corners only), holds Clock; replaces `Clock {}` in shell.qml
    - [x] Theme.qml: add `notchColor`, `notchRadius`, `notchPadding`
    - [x] Notch width = content width + padding; height = barHeight
    - [x] Dropdown on click: greeting, date, now playing (NotchPanel.qml)
    - [] Later: hover open, system/battery cards

## Volume
    - [x] Components/Volume.qml: icon + %, scroll to change, click to mute

## fcitx5-lotus
    - [x] Data/InputMethod.qml: poll `fcitx5-remote` (state) and `fcitx5-remote -n` (current input method)
    - [x] Widgets/InputMethodStatus.qml: show "VI" when `lotus` is active, "EN" otherwise, "--" if fcitx5 is not running
    - [x] Click toggles with `fcitx5-remote -t`
    - [x] Containers/TopBar.qml: place it left of Volume
    - [x] Left click opens `fcitx5-lotus-settings` (InputMethodStatus.qml, run detached)
    - [x] Move the VI/EN toggle from left click to right click

## Network settings (design: design/network-settings.md)
    - [x] Right click on NetworkStatus opens `nmtui` in alacritty
    - [x] i3 rule: float and center the `nmtui` window

## Night light (design: design/night-light.md)
    - [x] Data/NightLight.qml: temperature state, runs `gammastep -m randr`
    - [x] Widgets/NightLightStatus.qml: scroll changes temperature, right click toggles off
    - [x] Containers/TopBar.qml: place it left of the input method indicator
    - [x] Save the temperature and reapply it on bar start

## config.json
    - [x] Data/Config.qml: user settings in ~/.local/state/quickshell-polybar/config.json

# Refactor

## Kuru-like structure
    - [x] Layers/, Containers/, Widgets/, Generics/, Data/