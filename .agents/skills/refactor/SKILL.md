---
name: refactor
description: Refactor a module or code area end to end without changing behavior. The Explorer maps the code and writes a step plan, the Implementor executes it, the Auditor verifies tests and regressions. Use for "refactor X", "clean up Y", "restructure this module", "reduce duplication in Z", /refactor.
argument-hint: "<path|module|description>"
---

# Refactor

Same behavior, less code. Refactor only: no new features, no API changes the caller did not ask for.

If ponytail is available, invoke the `ponytail:ponytail` skill first — a refactor must shrink code, not move it around.

## 1. Scope

1. Turn the argument into a concrete scope: files, module, or symbol. If it names a whole repo, cut it to one layer or directory.
2. Detect stack, test command, and build command (`package.json`, `pyproject.toml`, `Cargo.toml`, `go.mod`, README, CI).
3. Run the test suite once to get a green baseline. Record pass/fail counts. If there are no tests covering the target area, add characterization tests first (or stop and say so) — a refactor without a safety net is a rewrite.
4. `git status` must be clean, or note the unrelated changes so they are not mixed into the refactor.

## 2. Explore (spawn the `explorer` subagent)

Prompt it with the scope and the baseline. Require it to write `docs/refactor-<slug>.md` with:

- **Current structure** — entry points, data flow, what each file does.
- **Problems** — duplication, dead code, coupling, unclear names, oversized functions. Quote file:line.
- **Steps** — ordered, smallest first. Each step: files touched, exact change, why it is behavior-preserving, test that proves it.
- **Risks** — what could break, callers to check.

Tell it explicitly: **do not spawn the planner or any other agent; stop after writing the plan.**

Show the step count and the first three steps to the user, then continue.

## 3. Execute (spawn the `implementor` subagent)

Give it the plan path and the test command. Require:

- One step at a time, reading each target file before editing.
- Run the relevant tests after every step, full suite at the end.
- Stop and report on the first failing step — do not "fix" it by changing behavior.
- Do not spawn the auditor; this skill does that.

## 4. Verify (spawn the `auditor` subagent)

Give it the plan path, files changed, and test counts. It must run the full suite, grep callers of every changed signature, and confirm behavior is unchanged. Minor fixups it may apply itself.

If the verdict is FAIL: send the findings back to the implementor **once**. Still failing → stop and report to the user.

## 5. Report

Two paragraphs max: what moved/merged/deleted, test result before vs after, and anything deferred. Then run `/ponytail-debt` only if the refactor added `shortcut:` comments.
