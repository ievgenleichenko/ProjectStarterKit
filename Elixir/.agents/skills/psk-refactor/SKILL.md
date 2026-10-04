---
name: psk-refactor
description: "Safely refactor code by anchoring changes with tests before and after."
---

Refactor the requested target using this protocol.

## Phase 1 — Understand

Before proposing anything:

- Read every affected file in full — don't skim.
- Grep for all callers and consumers of the code being changed so you know the blast radius.
- Build a mental map: what does this code currently do, what's wrong with it, and what must remain unchanged after the refactor.

## Phase 2 — Plan

Write a refactoring plan and present it to the user before touching any code. Wait for explicit approval.

A good plan answers:

- What changes — list each file and the specific types/functions being added, moved, renamed, or deleted.
- Why — be concrete. "Removes the same nil-check duplicated in 4 call sites" is useful. "Cleaner" is not.
- Risk — which callers need updating, whether any observable behavior changes, whether thread-safety or access control is affected.
- Tests — does existing test coverage touch this code? Will the refactor invalidate any tests? Are new tests needed?
Do not begin Phase 3 until the user approves.

## Phase 3 — Execute

Apply changes in dependency order (dependents after their dependencies). Apply all the Code Style rules and Code principles from AGENTS.md in full.

### Architecture

- Contexts should handle business logic and data access, not presentation.
- UI layer should stay thin and delegate logic to context modules.

## Phase 4 — Verify

Self-review the changes: ask yourself "Would senior developer approve this code?" If not, iterate until it meets that standard.
If the refactored code had no unit tests, or if the refactor changed behavior, invoke the `$psk-unit-tests`skill to add coverage before considering the task done.
Invoke `$psk-verify` skill to validate your work.
Report: what changed, test outcome, and any follow-up work the refactor surfaced.
