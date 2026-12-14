# color

Single-source color system. One palette file drives every component's theme
through `@key@` templates.

## Files

| File / Dir       | Tracked | Purpose                                     |
| ---------------- | ------- | ------------------------------------------- |
| `*.conf`         | yes     | palette definitions (`key=#RRGGBB`)         |
| `templates/*.tpl`| yes     | config templates with `@key@` placeholders  |
| `apply.sh`       | yes     | renders templates, validates, reloads WM    |
| `pick.sh`        | yes     | fuzzel picker bound to `$mod+Shift+t`       |
| `generated/`     | **no**  | rendered output (gitignored)                |

## Palettes

A palette is a `.conf` file with `key=#RRGGBB` lines:

```
bg=#111111
bg_dark=#0a0a0a
fg=#d0d0d0
muted=#6b6b6b
border=#2a2a2a
...
```

Every palette must define the same keys. Available palettes:

- `monochrome` — grayscale (default)
- `tokyo-night` — blue/purple dark theme

## Templates

Templates live in `templates/` and use `@key@` placeholders that `apply.sh`
replaces with palette values. Use `@key_nohash@` for the bare hex (without `#`).

| Template               | Generates             | Used by          |
| ---------------------- | --------------------- | ---------------- |
| `alacritty.toml.tpl`   | `alacritty.toml`      | alacritty        |
| `fuzzel.ini.tpl`       | `fuzzel.ini`          | fuzzel launcher  |
| `i3-colors.conf.tpl`   | `i3-colors.conf`      | i3 (borders+bar) |
| `i3status.conf.tpl`    | `i3status.conf`       | i3bar / swaybar  |
| `sway-colors.conf.tpl` | `sway-colors.conf`    | sway (borders, waybar exec) |
| `kurubar-colors.json.tpl` | `kurubar-colors.json` | kurubar (copied to `~/.local/state/kurukurubar/colors.json`) |
| `hyprfm.toml.tpl`      | `hyprfm.toml`         | HyprFM (copied to `~/.config/hyprfm/themes/system.toml`) |
| `waybar.css.tpl`       | `waybar.css`          | waybar           |

## Usage

```bash
./apply.sh                  # render default palette (monochrome)
./apply.sh tokyo-night      # render a specific palette
./apply.sh --no-reload      # render without reloading the WM
```

`apply.sh` validates:
1. All palette values must be `#RRGGBB`
2. No unresolved `@key@` placeholders after rendering

On success it reloads sway/i3 and sends `SIGUSR2` to waybar.

## Adding a palette

1. Copy an existing `.conf` and change the values.
2. Run `./apply.sh <name>` to verify all keys are defined.

## Adding a template

1. Create `templates/<name>.tpl` using `@key@` placeholders.
2. Run `./apply.sh` — the new file appears in `generated/`.
3. Point the target config at `~/.config/color/generated/<name>`.

## Live switching

`$mod+Shift+t` opens a fuzzel picker (`pick.sh`) listing all palettes.
Selecting one runs `apply.sh` and reloads everything.

`.bashrc` auto-renders on shell startup when any source file is newer
than the generated output.
