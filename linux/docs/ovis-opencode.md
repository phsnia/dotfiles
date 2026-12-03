# Ovis with OpenCode

Ovis is herdr's browser and phone client. Herdr's OpenCode integration lets it
show OpenCode agent state (working / blocked / done) and resume sessions.

## 1. Install Ovis

```sh
curl -fsSL https://ovis.sh/install.sh | sh
herdr plugin list   # devswha.ovis (Ovis) enabled
ovis status         # running http://127.0.0.1:7317
```

## 2. Install the OpenCode integration

```sh
herdr integration install opencode
herdr integration status            # opencode: current
```

This writes into `~/.config/opencode`, which is symlinked to
`linux/.config/opencode`:

- `plugins/herdr-agent-state.js` — reports agent state to herdr
- `herdr-tui-session.js` — TUI session bridge
- `tui.jsonc` — loads the bridge (`"plugin": ["./herdr-tui-session.js"]`)

Restart OpenCode afterwards (quit and run `opencode` in its pane) so the TUI
plugin is loaded.

## 3. Connect a browser or phone

```sh
ovis phone          # shows the phone address, starts Tailscale serve if needed
```

Or open <http://127.0.0.1:7317> on this PC. `ovis pair` gives a one-time code
and QR code without an Ovis account; `ovis login` adds the PC to an account.

## Update

Rerun the installer (`curl -fsSL https://ovis.sh/install.sh | sh`) and restart
Ovis. Reinstalling the OpenCode integration is only needed after a herdr
update changes its format.
