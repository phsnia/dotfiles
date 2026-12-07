client.focused          @blue@ @bg@ @blue@ @blue@
client.focused_inactive @border@ @bg@ @border@ @border@
client.unfocused        @bg_dark@ @muted@ @bg_dark@ @bg_dark@
client.urgent           @red@ @bg@ @red@ @red@
client.placeholder      @bg_dark@ @fg@ @bg_dark@ @bg_dark@

output * bg ~/dotfiles/imgs/bocchi-mono.jpg fill

exec env I3SOCK=$SWAYSOCK quickshell -p ~/.config/quickshell/kurukurubar
