# Plan: Link repo `.agents/` to `%USERPROFILE%\.agents` on Windows

## Context

`linux/arch/bootstrap.sh:283` already links `$REPO_DIR/.agents` to `$HOME/.agents`
via `link_config` (uncommitted). The Windows bootstrap has no equivalent: it only
links the PowerShell profile and (dead) shared Claude skills. Goal: make
`win/bootstrap.ps1` link `%USERPROFILE%\.agents` -> repo `.agents\`, reusing the
existing backup-before-link behavior. One directory symlink, nothing else.

Facts verified:
- `win/bootstrap.ps1:22-33` `$Config`; `$Config.SharedSkills` -> `shared\.claude\skills`
  which does not exist in this repo.
- `Link-SharedSkills` occupies 555-584, `Test-ProfileLinked` 593-597,
  `Complete-Bootstrap` 603-625 (called from `main:646`).
- `win/tests/Bootstrap.Tests.ps1` loads functions via AST (BeforeAll),
  *Complete-Bootstrap* context mocks `New-Item`, `Get-Item`, `Remove-Item`,
  `Test-Path`, `Link-SharedSkills` (637-707).
- Bootstrap runs elevated (`Assert-Administrator`), so `New-Item -ItemType SymbolicLink`
  needs no developer mode / unprivileged flag.

## Stack
- Language: PowerShell (Windows bootstrap), Pester tests
- Build: none (scripts run directly)
- Test: Pester, `pwsh -Command "Invoke-Pester ./win/tests/Bootstrap.Tests.ps1"`

## Steps

### Step 1: Add `Link-Agents` helper
**File(s)**: `win/bootstrap.ps1`, insert after `Link-SharedSkills` (after line 584,
before the `Test-ProfileLinked` comment at line 586).
**Changes**: One function, mirroring `Link-SharedSkills`'s backup logic and
reusing `Test-ProfileLinked` for the idempotent check. No new config key, no
per-skill/per-file loop.

```powershell
# Link the repo's .agents directory into %USERPROFILE%\.agents.
# A real existing directory is backed up, never deleted.
function Link-Agents {
    param(
        [string]$Source = (Join-Path (Split-Path $PSScriptRoot -Parent) '.agents'),
        [string]$Destination = (Join-Path $env:USERPROFILE '.agents')
    )
    if (-not (Test-Path $Source)) { Write-Host "==> No .agents directory; skipping."; return }
    if (Test-ProfileLinked -Path $Destination -Source $Source) {
        Write-Host "==> .agents already linked; skipping."; return
    }
    Write-Host "==> Linking .agents..."
    $item = Get-Item -LiteralPath $Destination -ErrorAction SilentlyContinue
    if ($item -and $item.LinkType -eq 'SymbolicLink') {
        Remove-Item -LiteralPath $Destination -Force
    } elseif ($item) {
        $backup = "$Destination.bak"
        if (Test-Path $backup) { Remove-Item -LiteralPath $backup -Recurse -Force }
        Move-Item -LiteralPath $Destination -Destination $backup
        Write-Host "==> Backed up $Destination -> $backup"
    }
    New-Item -ItemType SymbolicLink -Path $Destination -Target $Source | Out-Null
    Write-Host "==> Linked $Destination -> $Source"
}
```

Design notes:
- Existence of the destination is decided with `Get-Item`, not `Test-Path`, so a
  **broken symlink** at `%USERPROFILE%\.agents` is detected and removed (Get-Item
  returns the link object; Test-Path would say false and the later New-Item would
  throw on the existing path).
- `Test-ProfileLinked` already does exactly "is this a symlink to Source?" — reuse
  it; don't add a second predicate.
- `$PSScriptRoot` default matches how `$Config.SharedSkills` resolves the repo root;
  no new `$Config` entry (avoids test config drift).
- Do **not** change `$Config.SharedSkills` or `Link-SharedSkills`. The dead branch
  is out of scope: it silently skips on a missing source, costs one `Test-Path`,
  and removing it is unrelated churn.

**Depends on**: none
**Test**: Dedicated Pester context (Step 3).

### Step 2: Call it from `Complete-Bootstrap`
**File(s)**: `win/bootstrap.ps1`, line 618.
**Changes**: Add `Link-Agents` next to the existing skills call:

```powershell
    Link-SharedSkills
    Link-Agents
```

Before the state write (line 620). Order relative to `Link-SharedSkills` is
irrelevant; both are independent links.

**Depends on**: Step 1 (function must exist)
**Test**: Existing *Complete-Bootstrap* tests must mock `Link-Agents` (Step 3).

### Step 3: Update Pester tests
**File(s)**: `win/tests/Bootstrap.Tests.ps1`

1. **Loading test** (around lines 168-169): add
   `Get-Command Link-Agents -ErrorAction SilentlyContinue | Should Not BeNullOrEmpty`.

2. **`Complete-Bootstrap` BeforeEach** (after the `Link-SharedSkills` mock at
   line 664): add `Mock -CommandName Link-Agents -MockWith {}`.
   Without this the real function runs against `$env:USERPROFILE` during tests.
   With it, the existing `NewItems.Count` / `GetItemPaths` assertions stay valid.
   In one Complete-Bootstrap test (e.g. "skips when the profile is already linked",
   line 667) add `Assert-MockCalled Link-Agents -Times 1 -Exactly -Scope It` to
   prove the call is wired in.

3. **New `Context "Link-Agents"`** (place after the `Link-SharedSkills` context,
   line 730). Pin `Test-Path` to real filesystem behavior (Pester 3.4 mock leak),
   use real temp dirs for source/destination, and mock only the mutating cmdlets:

   - `It "links the directory when the destination is missing"`: create
     `$TempRoot\agents-src`, set `$Dest = $TempRoot\agents-dest` (absent);
     `Mock New-Item` recording `{ItemType,Path,Target}`, `Mock Get-Item { $null }`;
     call `Link-Agents -Source $src -Destination $Dest`;
     assert exactly one `SymbolicLink` with `Path = $Dest`, `Target = $src`.
   - `It "skips when already linked"`:
     `Mock Get-Item { [pscustomobject]@{ LinkType='SymbolicLink'; Target=@($src) } }`
     (`Test-ProfileLinked` uses `-contains`); call; assert `New-Item` 0 times.
   - `It "backs up a real destination directory"`: create real `$Dest` dir;
     `Mock Get-Item { [pscustomobject]@{ LinkType=$null } }`,
     `Mock Move-Item` recording, `Mock New-Item` recording;
     call; assert `Move-Item` called once with destination `"$Dest.bak"` and a
     `SymbolicLink` created at `$Dest`.
   - `It "skips when the source is missing"`: non-existent `-Source`;
     assert `New-Item` 0 times and no throw.

   Note: `Link-Agents` tests always pass `-Source` explicitly, so the
   `$PSScriptRoot` default is never evaluated and no AST reload line is needed
   (unlike `Complete-Bootstrap` at BeforeAll line 28).

**Depends on**: Steps 1-2
**Test command**:
```
pwsh -Command "Invoke-Pester ./win/tests/Bootstrap.Tests.ps1"
```
(On Windows: `Invoke-Pester .\win\tests\Bootstrap.Tests.ps1`.)

## Edge cases
| Case | Behavior |
|------|----------|
| Repo `.agents` missing | `Test-Path $Source` false -> logs skip, no link |
| Destination absent | create symlink |
| Destination is symlink to repo `.agents` | `Test-ProfileLinked` true -> skip (idempotent re-run) |
| Destination is symlink elsewhere | remove link, recreate (no backup needed for a link) |
| Destination is broken symlink | detected via `Get-Item`, removed, recreated |
| Destination is a real directory | moved to `%USERPROFILE%\.agents.bak`, then linked (data preserved) |
| Prior `.agents.bak` exists | deleted before the new backup (same as `Link-SharedSkills`; oldest backup is intentionally not kept) |
| Symlink permission | bootstrap is elevated, so `New-Item -ItemType SymbolicLink` succeeds |

## Risks
| Risk | Mitigation |
|------|-----------|
| Tests accidentally touch the real `%USERPROFILE%\.agents` | Mock `Link-Agents` in system-touching contexts; dedicated tests use temp dirs |
| Pester 3.4 mock leakage makes Test-Path lie | Re-pin `Test-Path` to real `File/Directory.Exists` in the new context, as existing contexts do |
| Backup deletion loses an older `.bak` | Mirrors existing `Link-SharedSkills`; acceptable and documented above |

## Out of scope
- Removing/repointing the dead `$Config.SharedSkills` branch (`shared\.claude\skills`).
- Debian bootstrap, per-skill or per-file linking (one directory link is correct).
- Committing the uncommitted `linux/arch/bootstrap.sh` change.
