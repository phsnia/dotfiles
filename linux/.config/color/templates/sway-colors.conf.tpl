client.focused          @blue@ @bg@ @blue@ @blue@
client.focused_inactive @border@ @bg@ @border@ @border@
client.unfocused        @bg_dark@ @muted@ @bg_dark@ @bg_dark@
client.urgent           @red@ @bg@ @red@ @red@
client.placeholder      @bg_dark@ @fg@ @bg_dark@ @bg_dark@

output * bg @bg@ solid_color

exec waybar -c ~/.config/waybar/config.jsonc -s ~/.config/color/generated/waybar.css
