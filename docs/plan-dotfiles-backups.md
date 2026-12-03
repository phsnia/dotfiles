# Plan: Consolidate bootstrap backups into ~/.dotfiles-backups

## Context
Both bootstrap scripts currently drop `.bak` copies next to the thing they
replace (`~/.config/i3.bak`, `%USERPROFILE%\.agents.bak`, etc.). Clutter spreads
across the home directory. This change moves every bootstrap backup under one
root per platform, mirroring the path relative to home so names stay unique:

- Linux: `$HOME/.dotfiles-backups/<rel>.bak`
- Windows: `%USERPROFILE%\.dotfiles-backups\<rel>.bak`

Examples:
- `~/.config/i3` -> `~/.dotfiles-backups/.config/i3.bak`
- `~/.claude/skills/auditor` -> `~/.dotfiles-backups/.claude/skills/auditor.bak`
- `~/.agents` -> `~/.dotfiles-backups/.agents.bak`
- `~/.bashrc` -> `~/.dotfiles-backups/.bashrc.bak`

Symlink/link logic is unchanged. Only the backup destination changes. One prior
backup is still replaced (remove-then-move), same as today.

## Stack
- Linux: Bash (`linux/arch/bootstrap.sh`), `set -Eeuo pipefail`.
- Windows: PowerShell / Pester 3.4 (`win/bootstrap.ps1`, `win/tests/Bootstrap.Tests.ps1`).
- No new dependencies.

## Test
- Windows:
  `powershell -NoProfile -Command "Invoke-Pester .\win\tests\Bootstrap.Tests.ps1"`
- Linux (no suite):
  `bash -n linux/arch/bootstrap.sh`

## Steps

### Step 1: Add a backup-path helper to `linux/arch/bootstrap.sh`
**File(s)**: `linux/arch/bootstrap.sh` (insert just above `link_config`, ~line 196)
**Changes**: Add one function that maps a destination to its backup path:

```bash
# Map a destination under $HOME to its path under ~/.dotfiles-backups.
backup_path() {
    local dest="$1" rel
    if [[ "$dest" == "$HOME"/* ]]; then
        rel="${dest#"$HOME"/}"
    else
        rel="${dest##*/}"   # outside $HOME: fall back to the leaf name
    fi
    printf '%s\n' "$HOME/.dotfiles-backups/$rel.bak"
}
```

**Depends on**: none
**Test**: `bash -n linux/arch/bootstrap.sh`; optionally source the file with a
temp `HOME` and check `backup_path "$HOME/.config/i3"` prints
`$HOME/.dotfiles-backups/.config/i3.bak`.

### Step 2: Use the helper in `link_config()`
**File(s)**: `linux/arch/bootstrap.sh` (~lines 216-219)
**Changes**: Replace the two `$dest.bak` lines with:

```bash
local backup
backup="$(backup_path "$dest")"
step 1 "Backing up existing $dest -> $backup"
mkdir -p "$(dirname "$backup")"
rm -rf "$backup"
mv "$dest" "$backup"
```

Keep the preceding symlink/diff/cmp removal block and `ln -sTfn "$src" "$dest"`
exactly as-is.
**Depends on**: Step 1
**Test**: `bash -n`; in a temp `HOME` with a real `~/.config/i3`, run
`link_config` and confirm `~/.dotfiles-backups/.config/i3.bak` exists and the
old `~/.config/i3.bak` is not created.

### Step 3: Use the helper in `write_bashrc_stub()`
**File(s)**: `linux/arch/bootstrap.sh` (~lines 239-242)
**Changes**: Replace the two `$dest.bak` lines with the same block as Step 2
(`dest` is already `$HOME/.bashrc`), keeping the marker check and the
`printf`/`chmod` that write the stub.
**Depends on**: Step 1
**Test**: `bash -n`; with a temp `HOME` containing a non-stub `~/.bashrc`,
confirm the old file lands at `~/.dotfiles-backups/.bashrc.bak`.

### Step 4: Add `Get-BackupPath` to `win/bootstrap.ps1`
**File(s)**: `win/bootstrap.ps1` (insert above `Link-SharedSkills`, ~line 546)
**Changes**: Add one helper (defaults keep real callers unchanged):

```powershell
# Map a path under home to its copy under the dotfiles backup root.
function Get-BackupPath {
    param(
        [Parameter(Mandatory)][string]$Path,
        [string]$HomeRoot = $env:USERPROFILE,
        [string]$BackupRoot = (Join-Path $env:USERPROFILE '.dotfiles-backups')
    )
    if ($Path.StartsWith($HomeRoot, [System.StringComparison]::OrdinalIgnoreCase)) {
        $rel = $Path.Substring($HomeRoot.Length).TrimStart('\', '/')
    } else {
        $rel = Split-Path $Path -Leaf
    }
    Join-Path $BackupRoot ("$rel.bak")
}
```

`$Config.StateDir` (`%USERPROFILE%\.dotfiles`) is untouched.
**Depends on**: none
**Test**: Pester unit tests in Step 7.

### Step 5: Use `Get-BackupPath` in `Link-SharedSkills()`
**File(s)**: `win/bootstrap.ps1` (~lines 574-578)
**Changes**: In the real-directory branch replace
`$backup = "$dest.bak"` with `$backup = Get-BackupPath -Path $dest`, and add
`New-Item -ItemType Directory -Path (Split-Path $backup -Parent) -Force | Out-Null`
before the existing `Test-Path`/`Remove-Item`/`Move-Item`. Keep the symlink
removal branch, `New-Item -ItemType SymbolicLink`, and logging as-is.
**Depends on**: Step 4
**Test**: Step 7 Pester coverage (helper mocked into temp).

### Step 6: Use `Get-BackupPath` in `Link-Agents()`
**File(s)**: `win/bootstrap.ps1` (~lines 602-605)
**Changes**: Replace `$backup = "$Destination.bak"` with
`$backup = Get-BackupPath -Path $Destination`, and add the same
`New-Item -ItemType Directory ... -Force` before the existing
`Test-Path`/`Remove-Item`/`Move-Item`. Keep `Test-ProfileLinked` skip and the
symlink branch unchanged.
**Depends on**: Step 4
**Test**: Step 7 Pester coverage.

### Step 7: Update/extend `win/tests/Bootstrap.Tests.ps1`
**File(s)**: `win/tests/Bootstrap.Tests.ps1`
**Changes**:
1. New `Context "Get-BackupPath"` (after `Link-SharedSkills`, before `Link-Agents`):
   - mirrors a path under a fake home:
     `Get-BackupPath -Path "$home\.claude\skills\auditor" -HomeRoot $home -BackupRoot $backupRoot`
     should equal `"$backupRoot\.claude\skills\auditor.bak"`.
   - falls back to the leaf for a path outside the home root:
     result equals `"$backupRoot\agents-dest.bak"`.
   Use temp paths from `$script:TempRoot`; pass `-HomeRoot`/`-BackupRoot`
   explicitly so no real `%USERPROFILE%` is touched.
2. In the `Link-Agents` "backs up a real destination directory" test (~lines
   775-790): add
   `Mock -CommandName Get-BackupPath -MockWith { Join-Path $script:TempRoot 'backups\agents.bak' }`
   and change the assertion to
   `$script:AgentMoves[0] | Should Be (Join-Path $script:TempRoot 'backups\agents.bak')`.
   This also keeps `Test-Path`/`Remove-Item` off the real `%USERPROFILE%`.
3. Optional but cheap: add a `Link-SharedSkills` backup test that mocks
   `Get-BackupPath` into `$script:TempRoot` and asserts `Move-Item -Destination`
   is the temp backup path. Reuse the existing BeforeEach.
**Depends on**: Steps 4-6
**Test**: run the Pester command above.

## Edge cases
- A destination outside `$HOME` / `%USERPROFILE%` maps to `<backupRoot>\<leaf>.bak`
  (all current call sites are under home, so this is only a safety fallback).
- Re-running bootstrap replaces the previous backup: `rm -rf` / `Remove-Item`
  then move, so stale content never accumulates.
- Nested backup directories are created with `mkdir -p` / `New-Item -Directory -Force`.
- Backup root itself is not a link target in any stage, so it is never backed up.
- Case-insensitive path matching on Windows avoids duplicate trees from casing.
- If the destination equals the home root, `rel` is empty; not reachable from any
  current caller.

## Risks
| Risk | Mitigation |
|------|------------|
| Linux `${dest#"$HOME"/}` misbehaves if `$HOME` has a trailing slash | `$HOME` is used unchanged elsewhere; keep the pattern consistent. Reviewer runs `bash -n` plus the temp-HOME check. |
| Pester 3.4 leaks `Test-Path`/`Remove-Item` mocks; real `%USERPROFILE%` could be touched | Mock `Get-BackupPath` into `$script:TempRoot` in the backup test, so all paths stay in temp. |
| Mocking `Get-BackupPath` hides real mirroring in the link flow | Dedicated `Get-BackupPath` unit tests cover the real mapping. |
| Editing Windows backup handling breaks existing link/skip logic | Only the backup expression and directory creation change; symlink checks untouched. |

## Out of scope
- No change to `$Config.StateDir` or state-file location.
- No new backup retention/rotation beyond "replace the one prior backup".
- No backup of the PowerShell `$PROFILE` link (line ~637 still just removes it).
- No changes to symlink creation, skill discovery, or agent linking behavior.
- No Linux test suite is introduced; only `bash -n` (and an optional manual temp-HOME check).
- No migration of already-existing `*.bak` files sitting next to old destinations.
