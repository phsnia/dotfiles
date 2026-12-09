---
name: grim-screenshot
description: >
  Take screenshots on a Wayland/Sway session with grim (+ slurp, wl-copy).
  Use when the user asks to capture the screen, a region, a window or an output,
  copy a screenshot to the clipboard, save a timestamped shot, or debug grim
  failing under sway. Covers multi-monitor, HiDPI scale, timing, and the user's
  existing keybinds.
argument-hint: "[file|clipboard|region|window]"
---

# grim screenshots (Wayland / Sway)

grim reads the compositor framebuffer directly. It only works inside the live
Wayland session: `WAYLAND_DISPLAY` and `XDG_RUNTIME_DIR` must be set. It cannot
run from cron, systemd timers, or a plain ssh shell.

## Check before use

```bash
command -v grim slurp wl-copy
swaymsg -t get_outputs -r | python3 -c "import json,sys; [print(o['name']) for o in json.load(sys.stdin)]"
```

No `jq` on this machine; the examples below use `python3` instead.

## Recipes

| Goal | Command |
|---|---|
| Whole desktop | `grim shot.png` |
| One output | `grim -o eDP-1 shot.png` |
| Region, interactive | `grim -g "$(slurp)" shot.png` |
| Region, dimmed background | `grim -g "$(slurp -d)" shot.png` |
| Region to clipboard | `grim -g "$(slurp)" - \| wl-copy` |
| Whole screen to clipboard | `grim - \| wl-copy` |
| Include cursor | `grim -c shot.png` |
| Timestamped file | `grim ~/Pictures/$(date +%F-%H%M%S).png` |
| JPEG | `grim -t jpeg -q 90 shot.jpg` |
| Force 1x scale | `grim -s 1 shot.png` |
| With delay | `sleep 3; grim -g "$(slurp)" shot.png` |

`slurp` prints `x,y WxH`, so a region can be passed literally:
`grim -g "100,200 800x600" shot.png`. Styling: `slurp -b 1e1e2ecc -c ff0000ff`
(background / border), `slurp -d` dims the screen while selecting.

## Capture one window

grim has no "click a window" mode (`-T` needs a foreign-toplevel identifier).
Get the focused window rect, then capture it:

```bash
swaymsg -t get_tree -r | python3 -c "import json,sys
stack=[json.load(sys.stdin)]
while stack:
    n=stack.pop()
    if n.get('focused'):
        r=n['rect']; print(str(r['x'])+','+str(r['y'])+' '+str(r['width'])+'x'+str(r['height'])); break
    stack.extend(n.get('nodes',[])+n.get('floating_nodes',[]))"
grim -g "5,33 1910x1042" shot.png
```

## Keybinds already configured in ~/.config/sway/config

| Key | Action |
|---|---|
| `Print` | full screen to clipboard |
| `Mod+Print` | select region to clipboard |
| `Ctrl+Shift+s` | select region (dimmed) to clipboard |
| `Mod+Shift+Print` | select region, save to `~/Pictures/screenshot-<date>.png` |

To save instead of copy: `bindsym $mod+Print exec grim -g "$(slurp)" ~/Pictures/$(date +%F-%H%M%S).png`

## Output rules

- Never overwrite an existing file silently; prefer a timestamped name.
- Write to `~/Pictures` for saved shots, `/tmp` for throwaway verification.
- Always report the full path of the file that was written.
- Quote geometry: `-g "x,y WxH"`.

## Troubleshooting

| Symptom | Cause / fix |
|---|---|
| `failed to connect to display` | not in the Wayland session; export `WAYLAND_DISPLAY=wayland-1` and `XDG_RUNTIME_DIR=/run/user/$(id -u)` if needed |
| Blank / black image | compositor not sway/wlroots, or wrong output name |
| `-o` error | list real names with `swaymsg -t get_outputs` |
| Image larger than screen | HiDPI scale; add `-s 1` |
| Wrong coordinates | multi-monitor layout; use `slurp` instead of typing geometry |
| Fullscreen game/DRM surface missing | compositor limitation, cannot be captured this way |

## Verify a capture

```bash
grim -o eDP-1 /tmp/shot.png
file /tmp/shot.png && ls -l /tmp/shot.png
```

## Limits

No annotation/drawing: grim is capture only (`satty`, `swappy` do that). No OCR:
use `tesseract`. Screen recording is `wf-recorder`, not grim.
