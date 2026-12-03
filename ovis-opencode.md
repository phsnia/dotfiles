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

## Usage monitor (plan limits)

Ovis 0.5.13 has a built-in, read-only usage monitor under
**Settings → Usage → Plan limits**. It shows the 5-hour session and weekly
limit of each AI subscription signed in on this PC. This setup only uses
Claude; nothing extra needs installing.

Enable it once, showing the percentage **used** (not remaining):

```sh
# Same as Settings → Usage → Plan limits, or through the local API:
python3 - <<'PY'
import json, urllib.request
url = "http://127.0.0.1:7317/api/preferences"
prefs = json.load(urllib.request.urlopen(url))
prefs["settings"]["showUsage"] = True
prefs["settings"]["usageCount"] = "used"    # used %, not left
prefs["settings"]["usageGlance"] = "session" # "session" (5h) or "week"
req = urllib.request.Request(url, data=json.dumps(prefs).encode(),
                             method="PUT", headers={"content-type": "application/json"})
urllib.request.urlopen(req).read()
PY
```

`usageGlance` picks which limit the strip shows (5-hour session or week);
tap the strip for every limit.

Check what it currently sees:

```sh
curl -s http://127.0.0.1:7317/api/usage | python3 -m json.tool
```

### Audit (2026-12-03)

| Provider | Source | Status | Detail |
| --- | --- | --- | --- |
| Claude | `~/.claude/.credentials.json` | working | Pro plan; session 4% used, week 21% used (shown as used %) |
| Ovis setting | `~/.config/ovis/preferences.json` | enabled | `showUsage: true`, `usageCount: used`, `usageGlance: session` |

Notes:

- Read-only: Ovis never refreshes tokens, so a stale sign-in must be renewed by
  using Claude once or signing in again.
- It only asks the provider while someone is looking (5-minute cache), never in
  the background.
- OpenCode is not shown here; it would need an OpenCode Go/Zen sign-in.

## Update

Rerun the installer (`curl -fsSL https://ovis.sh/install.sh | sh`) and restart
Ovis. Reinstalling the OpenCode integration is only needed after a herdr
update changes its format.
