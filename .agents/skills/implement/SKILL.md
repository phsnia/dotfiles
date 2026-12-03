---
name: implement
description: Run the full 3-agent pipeline — Planner designs, Implementor codes, Auditor verifies. Use for features, bug fixes, or any task that needs a plan before code. Trigger: /implement.
argument-hint: "[lite|full|ultra] <feature|bug|task description>"
---

# Implement

Full pipeline: **Planner → Implementor → Auditor**. The Planner produces a file-level plan, the Implementor executes it step by step, the Auditor verifies correctness and tests.

If ponytail is available, parse the first argument word: if it is `lite`, `full`, or `ultra`, use it as the ponytail level and treat the rest as the task description; otherwise default to `full`. Invoke `ponytail:ponytail <level>` before spawning any agent.

## 1. Spawn the `planner` agent

Pass:
- The full task description (the skill argument)
- Current working directory and project context
- Instruction: **write the plan to `docs/plan-<slug>.md` then stop — do NOT spawn implementor or auditor**

Wait for the plan file path in the result.

## 2. Spawn the `implementor` agent

Pass:
- Path to the plan file
- One-line task summary
- Test command (from plan's Stack section, or detect from project config)
- Instruction: **execute the plan then stop — do NOT spawn auditor**

Wait for the implementation summary (files changed, test results).

## 3. Spawn the `auditor` agent

Pass:
- Path to the plan file
- Files changed (from implementor result)
- Test results (pass/fail count)
- Bug fix flag if applicable (reproduction command)

If verdict is **FAIL**: send findings back to the `implementor` once. If still failing — stop and report to the user; do not loop further.

## 4. Report

Two sentences: what was built, audit verdict (PASS / PASS WITH NOTES / FAIL + blockers). List any items the Planner put in "Out of scope".
