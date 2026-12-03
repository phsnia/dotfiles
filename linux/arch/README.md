# Arch Linux

Dotfiles and installer for an Arch Linux (i3 / Xorg) setup.

`bootstrap.sh` installs packages and configures the system, then sources
`linux/.bashrc` from a stub and links `linux/.config/` and
`shared/.claude/skills/` into `$HOME`. See `arch-architecture.md` for the flow.

Only Claude Code skills are shared between Linux and Windows; Claude settings,
credentials and agents stay local (`~/.claude`).

## Structure

```text
dotfiles/
├── shared
│   └── .claude
│       └── skills
│           ├── auditor/
│           ├── ba/
│           ├── graphify/
│           ├── implement/
│           ├── implementor/
│           ├── planner/
│           └── refactor/
└── linux
    ├── .bashrc
    ├── .config
    │   ├── alacritty
    │   │   ├── alacritty.toml
    │   │   └── README.md
    │   ├── git
    │   │   ├── .env.example
    │   │   ├── config
    │   │   └── README.md
    │   ├── i3
    │   │   └── config
    │   ├── opencode
    │   │   ├── opencode.json
    │   │   ├── cli.json
    │   │   ├── agents/
    │   │   ├── commands/
    │   │   ├── plugins/
    │   │   └── skills/
    │   ├── rofi
    │   │   └── config.rasi
    │   ├── ssh
    │   │   ├── config
    │   │   ├── local.example
    │   │   └── README.md
    │   ├── tealdeer
    │   │   ├── config.toml
    │   │   └── pages
    │   │       ├── cheat.page.md
    │   │       ├── gitc.page.md
    │   │       └── sshc.page.md
    │   └── tmux
    │       └── tmux.conf
    └── arch
        ├── arch-architecture.md
        ├── bootstrap.sh
        ├── packages.txt
        └── README.md
```

## Scripts

| File | Purpose |
| --- | --- |
| `bootstrap.sh` | Install packages and dotfiles. Run as a normal user (it uses `sudo` internally). |
| `arch-architecture.md` | Mermaid flowchart of `bootstrap.sh`. |

```bash
./bootstrap.sh                 # run all stages
./bootstrap.sh core fonts      # run selected stages
./bootstrap.sh --help
```

Stages: `core`, `drivers`, `utilities`, `devkit`, `fonts`, `system`, `dotfiles`, `polkit`.

## Packages

`packages.txt` defines the packages installed by `bootstrap.sh`, one per line:

```text
<stage> <manager> <package>
```

- `stage` — `core`, `drivers`, `utilities`, `devkit`, `fonts`, or `polkit`
- `manager` — `pacman`, `aur` (via `yay`), or `mise`
- `package` — package or tool name

Blank lines and `#` comments are ignored. Within a stage, packages are
installed grouped by manager, in file order. To add or remove a package, edit
`packages.txt`; no script changes are needed.

Steps that are not package installs stay in `bootstrap.sh`: building `yay`,
enabling `ly` and Docker, Comic Mono download, timezone, linking the dotfiles,
and the polkit rule.

## Configs

| Directory | Purpose |
| --- | --- |
| `shared/.claude/skills/` | Claude Code skills, shared by Linux and Windows |
| `linux/.config/alacritty/` | Terminal emulator |
| `linux/.config/git/` | git config and credential setup (see `git/README.md`) |
| `linux/.config/i3/` | Window manager |
| `linux/.config/opencode/` | OpenCode agents, commands, skills and plugins |
| `linux/.config/rofi/` | Application launcher |
| `linux/.config/ssh/` | ssh config and include shim (see `ssh/README.md`) |
| `linux/.config/tealdeer/` | tldr client config and custom pages |
| `linux/.config/tmux/` | Terminal multiplexer |

## Managing

`~/.config/<name>` is a symlink into this repo, so edit those normally.
`~/.bashrc` is a generated stub that sources `linux/.bashrc`; edit the repo
file, not the stub. Then commit in `dotfiles/`:

```bash
cd ~/dotfiles
git status
git add linux/.config/alacritty/alacritty.toml
git commit -m "..."
```

Re-running `bootstrap.sh dotfiles` re-creates the links. If a destination
already exists and differs from the repo, it is backed up to `.bak` before
linking. Machine-local files live inside the linked directories but stay
gitignored.

Each `shared/.claude/skills/<name>` is linked to `~/.claude/skills/<name>`.
Claude settings, credentials and agents stay local.

On Windows, `win/bootstrap.ps1` links each `shared/.claude/skills/<name>` into
`%USERPROFILE%\.claude\skills\<name>` (existing real directories are backed up
to `.bak`). Claude settings, credentials and agents are not shared.

## Machine-local (gitignored)

These never leave the machine:

- `.config/git/.env` — git credentials (template: `.env.example`)
- `.config/git/local` — git identity
- `.config/ssh/local` — ssh hosts and identities (template: `local.example`)
- `.config/opencode/service.json` — OpenCode server password
- `.claude/` — Claude Code settings, credentials and agents (only `skills/` is shared)
- `.claude/skills/synced/` — generated skill cache

The `dotfiles` stage also writes a `~/.ssh/config` include shim and seeds
`~/.config/ssh/local` from `local.example` when missing.

Because `~/.config` is linked into this repo, these files physically live under
`linux/.config/` (for example `linux/.config/git/.env`) but remain gitignored.
Keep mode `600`; never commit them.
