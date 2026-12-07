client.focused          @blue@ @bg@ @blue@ @blue@ @blue@
client.focused_inactive @border@ @bg@ @border@ @border@ @border@
client.unfocused        @bg_dark@ @bg_dark@ @muted@ @bg_dark@ @bg_dark@
client.urgent           @red@ @bg@ @red@ @red@ @red@
client.placeholder      @bg_dark@ @bg_dark@ @fg@ @bg_dark@ @bg_dark@

bar {
    position top
    status_command i3status -c ~/.config/color/generated/i3status.conf
    colors {
        background @bg_dark@
        statusline @muted@
        separator  @border@
        focused_workspace  @blue@ @border@ @fg@
        active_workspace   @border@ @bg@ @muted@
        inactive_workspace @bg_dark@ @bg_dark@ @muted@
        urgent_workspace   @red@ @red@ @bg@
    }
}
