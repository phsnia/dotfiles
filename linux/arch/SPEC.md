# Arch Linux Bootstrap

## Table of Contents

1. [Problem Statement](#1-problem-statement)
2. [Software Requirements Specification (SRS)](#2-software-requirements-specification-srs)
3. [Use Cases](#3-use-cases)
4. [System Modules & Workflows](#4-system-modules--workflows)
5. [Domain Entity Design](#5-domain-entity-design)
6. [System Modeling & Diagrams](#6-system-modeling--diagrams)
7. [Software Architecture](#7-software-architecture)
8. [Database Design](#8-database-design)
9. [API Specification](#9-api-specification)
10. [Engineering Principles & Guidelines](#10-engineering-principles--guidelines)

---

## 1. Problem Statement

Setting up an Arch Linux workstation (i3/Xorg) requires installing ~60 packages across three package managers, configuring system services, symlinking dotfiles from a git repo, and writing machine-local secrets — all without breaking idempotency on re-runs. The user needs a single script that provisions a fresh system or updates an existing one, keeps configs version-controlled, and shares Claude Code skills with the Windows side of the same repo.

---

## 2. Software Requirements Specification (SRS)

### Functional Requirements

| ID | Requirement | Priority |
|----|-------------|----------|
| FR-01 | Install packages from `packages.txt` grouped by stage and manager | Must |
| FR-02 | Symlink `linux/.config/*` directories into `~/.config/` | Must |
| FR-03 | Symlink `shared/.claude/skills/*` into `~/.claude/skills/` | Must |
| FR-04 | Write a `.bashrc` stub that sources the repo copy | Must |
| FR-05 | Configure timezone (Asia/Ho_Chi_Minh) and enable NTP | Must |
| FR-06 | Build and install yay (AUR helper) from source | Must |
| FR-07 | Enable ly display manager and Docker services | Must |
| FR-08 | Write polkit rule for udiskie mount permissions | Must |
| FR-09 | Download external fonts (Comic Mono) to `/usr/local/share/fonts/` | Must |
| FR-10 | Backup existing configs that differ before overwriting | Must |
| FR-11 | Write `~/.ssh/config` include shim and seed `ssh/local` from template | Should |
| FR-12 | Allow running individual stages by name | Should |

### Non-Functional Requirements

| ID | Requirement |
|----|-------------|
| NFR-01 | Idempotent — re-running any stage produces the same result |
| NFR-02 | No root execution — script runs as normal user, escalates with `sudo` where needed |
| NFR-03 | Fail-fast — `set -Eeuo pipefail`; unknown stage or missing `packages.txt` → exit 1 |
| NFR-04 | Declarative packages — adding/removing a package requires editing `packages.txt` only |
| NFR-05 | Secrets never committed — machine-local files stay gitignored at mode 600 |

---

## 3. Use Cases

### UC-01: Fresh Arch Install

**Actor:** User  
**Precondition:** Fresh Arch system, repo cloned to `~/dotfiles`  
**Flow:**
1. User runs `./bootstrap.sh`
2. System update (`pacman -Syu`)
3. All 8 stages run in order: core → drivers → utilities → devkit → fonts → system → dotfiles → polkit
4. Workstation is fully provisioned

**Postcondition:** All packages installed, configs linked, services enabled.

### UC-02: Update a Single Stage

**Actor:** User  
**Precondition:** System already bootstrapped  
**Flow:**
1. User runs `./bootstrap.sh dotfiles`
2. Only the dotfiles stage runs
3. New configs linked, changed configs backed up

**Postcondition:** Dotfiles updated. Other stages untouched.

### UC-03: Add a New Package

**Actor:** User  
**Precondition:** System bootstrapped  
**Flow:**
1. User adds a line to `packages.txt`: `devkit pacman ripgrep`
2. User runs `./bootstrap.sh devkit`
3. `install_packages` detects `ripgrep` is missing, installs it

**Postcondition:** Package installed. No script changes needed.

---

## 4. System Modules & Workflows

### Modules

| Module | File | Responsibility |
|--------|------|---------------|
| Package installer | `bootstrap.sh` → `install_packages()`, `install_stage_packages()` | Read `packages.txt`, install missing packages by manager |
| Package registry | `packages.txt` | Declarative package list (stage × manager × package) |
| Config linker | `bootstrap.sh` → `link_config()`, `dotfiles()` | Symlink repo configs into `$HOME`, backup conflicts |
| Bashrc writer | `bootstrap.sh` → `write_bashrc_stub()` | Write idempotent stub that sources repo `.bashrc` |
| System configurator | `bootstrap.sh` → `system()` | Timezone + NTP |
| Service enabler | `bootstrap.sh` → `utilities()`, `devkit()` | Enable ly, Docker |
| Polkit writer | `bootstrap.sh` → `polkit()` | Write udiskie mount rule |
| Font installer | `bootstrap.sh` → `fonts()` | Repo fonts via pacman + external fonts via curl |
| Stage orchestrator | `bootstrap.sh` → `main()` | Parse args, validate, run stages in order |

### Stage Workflow

```
main() parse args
  → validate stages (STAGE_MAP)
  → check packages.txt exists
  → sudo pacman -Syu
  → for each stage: call stage function
```

---

## 5. Domain Entity Design

| Concept | Classification | Justification |
|---------|---------------|---------------|
| `Stage` | Value Object | Immutable name string; compared by value; no lifecycle |
| `PackageEntry` | Value Object | Immutable tuple (stage, manager, package); no identity |
| `LinkTarget` | Entity | Source-destination pair with mutable filesystem state (exists, linked, backed-up) |
| `Bootstrap` | Aggregate Root | Orchestrates all stages; invariant: no root, idempotent outcome |

### packages.txt Schema

| Field | Type | Nullable | Valid Values |
|-------|------|----------|-------------|
| `stage` | String | NOT NULL | `core`, `drivers`, `utilities`, `devkit`, `fonts`, `polkit` |
| `manager` | String | NOT NULL | `pacman`, `aur`, `mise` |
| `package` | String | NOT NULL | Valid package name for the manager |

### Linked Configs

| Source (repo) | Destination | Method |
|---------------|-------------|--------|
| `linux/.config/<name>` | `~/.config/<name>` | Symlink |
| `shared/.claude/skills/<name>` | `~/.claude/skills/<name>` | Symlink |
| `.agents` | `~/.agents` | Symlink |
| `linux/.bashrc` | `~/.bashrc` | Stub file |
| `~/.config/ssh/config` | `~/.ssh/config` | Include shim |

Configs: alacritty, git, i3, opencode, rofi, ssh, tealdeer, tmux.

### Machine-Local (gitignored)

| File | Purpose |
|------|---------|
| `.config/git/.env` | Git credentials (template: `.env.example`) |
| `.config/git/local` | Git identity |
| `.config/ssh/local` | SSH hosts & keys (template: `local.example`) |
| `.config/opencode/service.json` | OpenCode server password |
| `.claude/` (except `skills/`) | Claude settings, credentials, agents |

---

## 6. System Modeling & Diagrams

### Bootstrap Flow

```mermaid
flowchart TD
    START([Start bootstrap.sh]) --> ARGS["Parse arguments<br/>Default: install first, then bootstrap"]
    ARGS --> ROOT{Running as root?}
    ROOT -->|Yes| ERR["Error: run as a normal user"]
    ROOT -->|No| HELP{Help requested?}
    HELP -->|Yes| USAGE["Print usage"]
    USAGE --> EXIT0([Exit 0])
    HELP -->|No| VALID{Valid stage names?}
    VALID -->|No| ERR
    VALID -->|Yes| UPDATE["Full system update<br/>sudo pacman -Syu"]

    UPDATE --> PKG["Read packages.txt<br/>stage manager package"]
    PKG --> CORE

    subgraph INSTALL["1. Install software"]
        direction TB
        CORE["core — base packages"]
        DRIVERS["drivers — graphics / Vulkan"]
        UTILITIES["utilities — WM, Xorg, audio, yay + AUR"]
        DEVKIT["devkit — mise, Docker, toolchain, IDEs"]
        FONTS["fonts — Noto / DejaVu / Liberation + Comic Mono"]
        CORE --> DRIVERS --> UTILITIES --> DEVKIT --> FONTS
    end

    FONTS -->|"software ready"| SYSTEM

    subgraph BOOTSTRAP["2. Bootstrap (config)"]
        direction TB
        SYSTEM["system — timezone + NTP"]
        DOTFILES["dotfiles — link ~/.config/* and shared skills"]
        POLKIT["polkit — udiskie mount rules"]
        SYSTEM --> DOTFILES --> POLKIT
    end

    POLKIT --> DONE([All done])
    ERR --> EXIT1([Exit 1])
```

### link_config Flow

```mermaid
flowchart TD
    IN([link_config src dest]) --> SYM{dest is symlink?}
    SYM -->|Yes| RM1["rm -f dest"] --> LINK
    SYM -->|No| DIR{src and dest are dirs?}
    DIR -->|Yes| DIFF{diff -rq matches?}
    DIFF -->|Yes| RM2["rm -rf dest"] --> LINK
    DIFF -->|No| BACKUP
    DIR -->|No| CMP{cmp -s matches?}
    CMP -->|Yes| RM3["rm -f dest"] --> LINK
    CMP -->|No| EXISTS{dest exists?}
    EXISTS -->|No| LINK
    EXISTS -->|Yes| BACKUP["mv dest ~/.dotfiles-backups/...bak"]
    BACKUP --> LINK["ln -sTfn src dest"]
```

### Package Install Flow

```mermaid
flowchart LR
    TXT["packages.txt"] -->|awk filter| PKG["packages_for(stage, manager)"]
    PKG --> CHK{pacman -Q installed?}
    CHK -->|Yes| SKIP([Skip])
    CHK -->|No| MGR{manager?}
    MGR -->|pacman| PAC["sudo pacman -S --needed"]
    MGR -->|aur| YAY["yay -S --needed"]
    MGR -->|mise| MISE["mise use -g"]
```

---

## 7. Software Architecture

### Structure

```
linux/arch/
├── bootstrap.sh      # Single entry point — all logic
├── packages.txt      # Declarative package registry
├── SPEC.md           # This document
├── README.md         # Usage guide
└── Doxyfile          # Doxygen config (for bash doc generation)
```

### Design Decisions

| Decision | Rationale |
|----------|-----------|
| Single script, no library imports | Simplicity; no dependency on framework. Entire system is one file + one data file. |
| `packages.txt` as data, not code | Adding a package never requires editing bash logic. |
| Symlinks for configs | Edits to `~/.config/*` propagate to the repo automatically. |
| Stub for `.bashrc` instead of symlink | Editors that write-then-rename break symlinks; a stub survives atomic writes. |
| `~/.dotfiles-backups/` for conflicts | Non-destructive: user's existing configs are preserved, not overwritten. |
| Skills shared, settings local | Claude Code skills are project-portable; credentials and agents are machine-specific. |
| `set -Eeuo pipefail` | Fail-fast on any error, undefined variable, or broken pipe. |

### Dependencies

| Dependency | Purpose | Installed by |
|------------|---------|-------------|
| `pacman` | System package manager | Arch base |
| `yay` | AUR helper | Built from source in `utilities` stage |
| `mise` | Polyglot tool version manager | `devkit` stage via pacman |
| `curl` | Font download | `fonts` stage via pacman |
| `sudo` | Privilege escalation | Arch base |

---

## 8. Database Design

Not applicable. State is the filesystem:

| "Table" | Storage | Key |
|---------|---------|-----|
| Packages | `packages.txt` | `(stage, manager, package)` |
| Installed packages | pacman database (`/var/lib/pacman/`) | package name |
| Configs | Symlinks in `~/.config/` | directory name |
| Backups | `~/.dotfiles-backups/` | relative path + `.bak` |
| Secrets | Gitignored files in `linux/.config/` | file path |

---

## 9. API Specification

### CLI Interface

```
Usage: bootstrap.sh [stage ...]

Stages: core, drivers, utilities, devkit, fonts, system, dotfiles, polkit

With no arguments: all stages in default order.
```

| Input | Behavior | Exit code |
|-------|----------|-----------|
| (none) | Run all stages: core → drivers → utilities → devkit → fonts → system → dotfiles → polkit | 0 |
| `core fonts` | Run only named stages in given order | 0 |
| `--help` / `-h` | Print usage | 0 |
| `banana` | "Unknown stage: banana" + usage | 1 |
| Run as root | "Do not run this script as root" | 1 |
| Missing `packages.txt` | "Missing package list" | 1 |

### Environment Variables

| Variable | Default | Purpose |
|----------|---------|---------|
| `POLKIT_USER` | `phng` | Username written into the polkit mount rule |

### Internal Functions

| Function | Signature | Purpose |
|----------|-----------|---------|
| `install_packages` | `(...pkg)` | Install missing pacman packages |
| `packages_for` | `(stage, manager)` | Read packages from `packages.txt` |
| `install_stage_packages` | `(stage, [manager=pacman])` | Install a stage's packages for one manager |
| `link_config` | `(src, dest)` | Symlink with backup-on-conflict |
| `backup_path` | `(dest)` | Map dest to `~/.dotfiles-backups/` path |
| `write_bashrc_stub` | `()` | Write idempotent `.bashrc` stub |
| `system` | `()` | Timezone + NTP |
| `dotfiles` | `()` | Link all configs and shared skills |
| `polkit` | `()` | Install polkit packages + write mount rule |
| `core`, `drivers`, `utilities`, `devkit`, `fonts` | `()` | Install stage packages + stage-specific setup |

---

## 10. Engineering Principles & Guidelines

### Business Rules

| ID | Rule | Consequence | Enforced by |
|----|------|-------------|-------------|
| BR-01 | No root execution | Exit 1 | `main()` |
| BR-02 | Idempotent installs | Skip installed packages | `install_packages()` |
| BR-03 | Backup before overwrite | Existing differing path → `~/.dotfiles-backups/*.bak` | `link_config()` |
| BR-04 | Identical files replaced silently | No backup if content matches | `link_config()` |
| BR-05 | Bashrc stub idempotent | Skip if marker present | `write_bashrc_stub()` |
| BR-06 | Skills shared, settings local | Only `shared/.claude/skills/*` linked | `dotfiles()` |
| BR-07 | SSH shim only | Write `Include`; warn if missing | `dotfiles()` |

### Edge Cases

| # | Case | Behavior | Risk |
|---|------|----------|------|
| 1 | Symlink to different valid config | Silently replaced, no backup | User's custom override lost |
| 2 | `shared/.claude/skills/` missing | Glob empty, no error | Skills not linked, no warning |
| 3 | `POLKIT_USER` pre-set in env | Accepted; embedded in JS polkit rule | Injection if attacker controls env |
| 4 | Concurrent `bootstrap.sh` runs | Race on `pacman -Q` → `-S` | `--needed` flag mitigates |
| 5 | Duplicate PATH in `.bashrc` | `$HOME/.local/bin` exported twice | Harmless but messy |

### Acceptance Criteria

```gherkin
Feature: Arch Linux bootstrap

  Scenario: Full bootstrap on a fresh Arch install
    Given a fresh Arch system with the repo cloned to ~/dotfiles
    And the user is not root
    When the user runs ./bootstrap.sh
    Then all 8 stages run in default order
    And all packages from packages.txt are installed
    And ~/.config/{alacritty,git,i3,opencode,rofi,ssh,tealdeer,tmux} are symlinks
    And ~/.bashrc is a stub sourcing linux/.bashrc
    And timezone is Asia/Ho_Chi_Minh with NTP enabled

  Scenario: Re-run dotfiles preserves overrides
    Given ~/.config/alacritty is a real directory with user-modified files
    When the user runs ./bootstrap.sh dotfiles
    Then existing dir is moved to ~/.dotfiles-backups/.config/alacritty.bak
    And ~/.config/alacritty is a symlink to linux/.config/alacritty

  Scenario: Root execution rejected
    Given EUID is 0
    When the user runs ./bootstrap.sh
    Then exit 1 with "Do not run this script as root"

  Scenario: Unknown stage rejected
    Given argument is "banana"
    When the user runs ./bootstrap.sh banana
    Then exit 1 with "Unknown stage: banana" and usage

  Scenario: Identical config re-linked without backup
    Given ~/.config/tmux contents match linux/.config/tmux
    When the user runs ./bootstrap.sh dotfiles
    Then replaced with symlink, no .bak created
```

### Adding a Package

Edit `packages.txt` only. No script changes needed.

```text
devkit     pacman  ripgrep
```

Then: `./bootstrap.sh devkit`

### Adding a Config Directory

1. Add the directory under `linux/.config/<name>/`
2. Add `<name>` to the `CONFIGS` array in `dotfiles()`
3. Run `./bootstrap.sh dotfiles`
