general {
        colors = true
        interval = 5
        separator = "  "
        color_good = "@green@"
        color_degraded = "@yellow@"
        color_bad = "@red@"
}

order += "battery all"
order += "volume master"
order += "tztime local"

battery all {
        format = "[%percentage]"
        format_down = ""
        status_chr = ""
        status_bat = ""
        status_full = ""
        integer_battery_capacity = true
        low_threshold = 20
        threshold_type = percentage
}

volume master {
        format = "[%volume]"
        device = "pulse"
}

tztime local {
        format = "[%H:%M]"
}
