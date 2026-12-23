---
name: psk-refactor
description: "Plan and execute behavior-preserving refactors of Elixir modules, Phoenix contexts, Ecto queries and their callers. Use for structural changes requiring an approved plan and before-and-after tests."
---

# Refactor Elixir code

Use this workflow for structural changes. For readability cleanup confined to a recent diff, use `psk-code-simplifier` directly.

## Phase 1 — Understand

Before proposing changes, read the applicable project instructions and inspect the working tree. Identify existing edits to preserve.

- Read every affected source and test file in full. Trace the public entry points through their implementations and back to all callers.
- Search for aliases, imports, function captures and indirect consumers such as router actions, LiveView events, callbacks, jobs and configured modules. Check external consumers before treating an exported function with no local callers as unused.
- Describe the concrete problem and the behavior that must survive. Include function names and arities, argument order, return tuples, errors, authorization and observable side effects where relevant.
- Map each important behavior to an existing test or a gap in coverage. Run focused ExUnit cases with `mix test path/to/file_test.exs:LINE`.

## Phase 2 — Plan and get approval

Present a plan before editing source or tests. Include the following details.

- **What changes** — List each affected file and the modules or functions to add, move, rename or remove. Identify callers that need updating.
- **Why** — Explain the benefit in terms of the current code. For example, moving a repeated ownership check into a scoped context query removes three places where the checks can diverge.
- **Risk** — Identify contracts that could change, including access control, database work, concurrency and failure behavior. Separate any requested behavior change from the structural work.
- **Tests** — List the baseline checks, missing cases to add before implementation and final verification steps.

Wait for explicit approval of the plan before Phase 3. If the user already approved the same plan, proceed without asking again. For a plan-only request, end here. If new evidence requires a material change to the approved scope or public contract, explain the impact and get approval for that change before implementing it.

## Phase 3 — Execute

### Establish the baseline

Run the focused tests against the original implementation and record results, including any existing failures. Use `psk-unit-tests` to cover missing observable behavior before moving code. Confirm the new tests pass against the original implementation. If a test exposes a bug, report it separately and clarify the intended behavior before changing that path.

For example, before consolidating record lookups, check the outcomes for an authorized record, a missing ID and another owner's record. For writes, verify that denied requests leave persisted data unchanged.

### Refactor in dependency order

Apply the Phoenix and Elixir rules. Make one coherent change at a time, update its callers and rerun the relevant tests before moving on. Keep unrelated cleanup out of the diff.

- **Phoenix** — Keep business decisions and data access in contexts. Let controllers and LiveViews handle transport, interaction and presentation. Preserve response status, JSON shape, redirects and user-visible errors.
- **Ecto** — Preserve scope filters, preloads, ordering, pagination and transaction boundaries. Compare query counts on representative data when moving database work. Keep notifications and jobs on the correct side of commit.
- **Elixir and OTP** — Preserve clause precedence, tagged error tuples, exception behavior, process ownership, supervision and message order. Check that changing an eager or lazy pipeline preserves when side effects occur.

Search again for references to moved or deleted code. Update affected documentation and specs. Retire obsolete paths only after accounting for their consumers.

## Phase 4 — Verify and report

1. Review the final diff against the approved plan. Trace both successful and failing paths through the updated callers. Check for accidental API changes, weakened assertions and unrelated edits.
2. Rerun the baseline cases and compare outcomes. Investigate any difference before accepting it. Repair regressions without changing tests merely to match the new implementation.
3. Run `psk-elixir-verify` for simplification, comment review, compilation, formatting, lint and the relevant suite. It invokes `psk-code-simplifier`. Reuse checks on unchanged code and repeat affected tests after any further edits.
4. Report what changed and why, which contracts were preserved, before-and-after results, blocked checks and any remaining risks or follow-up work. Distinguish known baseline failures from new regressions.

## Task Completion

- When everything is ready, ask yourself **"Would a senior Elixir engineer approve this?"** If not, iterate until the code meets that standard.
