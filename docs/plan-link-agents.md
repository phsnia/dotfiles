# Plan: Symlink .agents from dotfiles to ~

## Context

The repo has `.agents/` at the repo root (`/home/phng/dotfiles/.agents/`) containing skills (ponytail, planner, etc.), commands, and rules. Claude Code and other agents look for `~/.agents/` at runtime. Currently `~/.agents` does not exist.

The `dotfiles()` stage in `linux/arch/bootstrap.sh:254` already symlinks configs into `$HOME` using `link_config()` (line 205). The same function handles backup-then-link safely.

## Stack
- Shell: bash
- Installer: `linux/arch/bootstrap.sh`

## Steps

### Step 1: Add `.agents` symlink to the `dotfiles()` stage

**File(s)**: `linux/arch/bootstrap.sh`
**Changes**: After the existing Claude skills loop (line 281), add one `link_config` call:

```bash
link_config "$REPO_DIR/.agents" "$HOME/.agents"
```

This reuses `link_config` which already handles: existing symlink removal, directory diff + backup, and `ln -sTfn`.

**Depends on**: none
**Test**: Run `./bootstrap.sh dotfiles`, then verify `ls -la ~/.agents` points to the repo's `.agents/`.

## Risks

| Risk | Mitigation |
|------|-----------|
| User has a real `~/.agents` dir with local-only content | `link_config` backs it up to `~/.agents.bak` before linking |

## Out of scope
- Windows support (`win/` has its own setup)
- Debian support (`linux/debian/insta.sh` — separate script, not touched)
- Per-skill symlinking (one link for the whole directory is simpler and correct)
