# Checklist: Link repo `.agents/` to `%USERPROFILE%\.agents` (Windows)

Source plan: `docs/plan-win-agents.md`

## Step 1 — `Link-Agents` helper
- [x] Function added to `win/bootstrap.ps1` after `Link-SharedSkills`.
- [x] Defaults: `Source` = repo `.agents`, `Destination` = `%USERPROFILE%\.agents`.
- [x] Skips when source is missing.
- [x] Reuses `Test-ProfileLinked` for the idempotent check.
- [x] Removes an existing symlink, backs up a real directory to `.agents.bak`.
- [x] Creates `New-Item -ItemType SymbolicLink`.
- [x] No new `$Config` key; `$Config.SharedSkills` / `Link-SharedSkills` untouched.

## Step 2 — Wire into `Complete-Bootstrap`
- [x] `Link-Agents` called next to `Link-SharedSkills`, before the state write.

## Step 3 — Pester tests
- [x] Loading test asserts `Link-Agents` exists.
- [x] `Complete-Bootstrap` context mocks `Link-Agents`.
- [x] One `Complete-Bootstrap` test asserts `Link-Agents` is called exactly once.
- [x] New `Context "Link-Agents"` with 4 tests:
  - [x] links the directory when the destination is missing
  - [x] skips when already linked
  - [x] backs up a real destination directory
  - [x] skips when the source is missing
- [x] `Test-Path` re-pinned to real filesystem behavior (Pester 3.4 leak).
- [x] Tests use temp dirs; no real `%USERPROFILE%\.agents` touched.

## Verification
- [x] `powershell -NoProfile -Command "Invoke-Pester .\win\tests\Bootstrap.Tests.ps1"` → 43 passed, 0 failed.

## Notes / deviations
- `New-Item -Target` is a dynamic parameter that the Pester 3.4 mock cannot
  capture, so the "links the directory" test asserts `ItemType`/`Path` only
  (same limitation already documented in the `Complete-Bootstrap` test).
- `records the result in the state file` now also mocks `Link-SharedSkills`,
  which `Complete-Bootstrap` already invoked before this change; the test's
  `$script:Config` has no `SharedSkills`, so the real call threw on `Test-Path ''`.
