* {
    font-family: "Comic Mono", monospace;
    font-size: 10px;
    min-height: 0;
    border-radius: 0;
}

window#waybar {
    background: @bg_dark@;
    color: @muted@;
    border-bottom: 1px solid @border@;
}

#workspaces {
    margin: 0;
    padding: 0;
}

#workspaces button {
    padding: 2px 2px;
    margin: 2px;
    background: transparent;
    color: @fg@;
    border: none;
    border-radius: 0;
    font-weight: bold;
    opacity: 1;
}

#workspaces button.focused,
#workspaces button.active {
    background: @white@;
    color: @black@;
}

#workspaces button.urgent {
    background: @red@;
    color: @bg@;
}

#window {
    padding: 0 10px;
    color: @fg@;
}

#battery,
#pulseaudio,
#clock {
    padding: 5px 10px;
    background: @bg_dark@;
    color: @muted@;
    border-left: 1px solid @border@;
}

#battery.warning {
    color: @yellow@;
}

#battery.critical {
    color: @red@;
}
