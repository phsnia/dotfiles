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