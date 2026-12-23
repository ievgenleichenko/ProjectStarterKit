---
name: psk-ios-verify
description: "Build the iOS app, fix all compiler errors and warnings in modified files, fix all SwiftLint violations in modified files, and run the full unit test suite. Use this skill whenever the user says \"verify\", \"check my changes\", \"make sure this builds\", \"fix warnings\", \"clean up my code\", \"run tests\", \"is this ready?\", or asks to validate their working changes before committing or raising a PR. Also invoke automatically at the end of any feature implementation, refactor, or bug fix task as the final quality gate."
---

# Verify

An eight-phase quality gate for iOS changes: scope → style → logging → simplify → comments → build and lint → test → report.

---

## Phase 1 — Determine scope

Before running anything, identify which files are in play:

```bash
git status --short
git diff --name-only
git diff --cached --name-only
git ls-files --others --exclude-standard
```

Include staged, unstaged and untracked files in scope. For committed work include `git diff --name-only BASE...HEAD`. For a first implementation include all created files. Protect unrelated changes. Count the modified files for Phase 6.

---

## Phase 2 — Check code style

Make sure the code adheres to Swift style rules that are listed in the iOS application guide. Fix any violations.

Review every changed hunk manually in addition to running SwiftLint.

- **Wrapped calls:** no argument on the line after `(`, no line starting with `)`. First argument on the opening-bracket line, the rest aligned under it, `)` on the last argument's line. Shorten a long receiver with a local `let` rather than breaking after `(`.
  `grep -nE '\($|^[[:space:]]*\)' <changed files>` identifies lines for review.
- **Comments describe the code as written** — no clause about what it is not, what it replaced, what another implementation would do, or why it changed ("rather than…", "instead of…", "used to…").
- No force unwraps / `as!` / `try!`, no `default` in exhaustive enum switches, no shorthand optional binding (`if let self`).

## Phase 3 — Check logging coverage

Every changed file must carry the level of logging the **Logging** section of the iOS application guide prescribes for its layer. Read each changed hunk and ask what a support engineer reading the system log would need to reconstruct what happened.

Walk the changed files by layer:

- **Services, coordinators, state machines** — is every outcome logged? Every failure path, every branch a support engineer would need to reconstruct the run? A step transition with no line is a gap.
- **View models** — is every user-driven decision and async result logged? Silent early returns (`guard … else { return }` that abandons the action) are the most common miss.
- **Routers** — the destination decision is logged either here or in the caller, never in both, never in neither.
- **Views** — should be near-silent; flag logging that belongs in the view model instead.

Then check the lines themselves:

```bash
grep -n "Logger.log" <changed files>
```

- Use one uppercase category per feature across all layers.
- Level fits: `.error` for failures, `.debug` for frequent/bulk detail, `.info` otherwise.
- **No personal data** — no field values, names, emails, scanned codes, search queries, form answers. This is the one item to fail hard on: ids, counts, types and statuses only.
- Never duplicate a line a dependency already logs.
- No log on a path that is supposed to be dead — a feature-flag guard, an unreachable branch. Remove those.

Add the missing lines and fix the offending ones before moving on.

## Phase 4 — Simplify

Invoke the `psk-code-simplifier` skill on the modified files.

## Phase 5 — Clean up comments

Invoke the `psk-comments-cleanup` skill on the modified files. It runs after simplifying, so it sees the final code.

Skip Phases 4 and 5 when they already ran on the same changes in this task (e.g. `psk-ios-refactor` invoked them before calling this skill).

---

## Phase 6 — Build and fix

### 6a. Run the build

Set `SCHEME` to the shared app scheme.

```bash
xcodebuild -scheme "$SCHEME" -destination 'platform=iOS Simulator,name=iPhone 17' build 2>&1
```

Parse the output. Group every diagnostic into one of three buckets:

| Bucket | Examples |
|--------|---------|
| **Compiler errors** | `error:` — prevent building entirely |
| **Compiler warnings** | `warning:` from Swift / Clang |
| **SwiftLint violations** | `warning:` lines containing rule names in brackets like `[force_cast]`, or violations reported by the SwiftLint build phase |

For each diagnostic, record: file path, line, column, message, and rule name (for SwiftLint).

### 6b. Fix compiler errors first

Errors must be resolved before anything else compiles. Fix compilation failures caused by this change, including affected callers. Report unrelated blockers separately. Never overwrite unrelated work.

### 6c. Fix warnings and SwiftLint violations in modified files

**Only fix issues where the diagnostic's file path is inside the modified-files set** (from Phase 1). Leave issues in unrelated files untouched — fixing them is out of scope and creates noisy diffs.

For each fixable issue:

1. **Assess the blast radius** of the fix:
   - *Contained*: the fix touches only the file(s) already in the modified set → fix it directly without asking.
   - *Broad*: the fix requires modifying files outside the modified set (e.g., updating callers in 3+ unrelated files, changing a shared type's API, or restructuring a module) → **stop and ask the user** before proceeding. Describe exactly what would need to change and why.

2. Apply the fix, following all Swift style rules (no `!`, `as!`, `try!`, no default case on exhaustive enums, etc.).

### 6d. Rebuild to confirm

After fixing, rebuild:

```bash
xcodebuild -scheme "$SCHEME" -destination 'platform=iOS Simulator,name=iPhone 17' build 2>&1
```

If new issues appear, fix them with the same blast-radius logic. Repeat until the build is clean.

---

Pass the changed Swift file paths to `swiftlint lint --strict --config .swiftlint.yml`. Resolve violations and rebuild after fixes. Reapply both cleanup passes to repaired lines.

## Phase 7 — Run unit tests

```bash
xcodebuild -scheme "$SCHEME" -destination 'platform=iOS Simulator,name=iPhone 17' test 2>&1
```

Parse for test failures. For each failure:

1. Read the failing test and the code it exercises.
2. Determine whether the failure is in the test or in the implementation.
3. If it is in code within the modified-files set → fix it and re-run.
4. If fixing requires touching many files outside the modified set → ask the user before proceeding.

Confirm the test bundle ran and the expected tests were discovered. Repeat until all tests pass. For changed screens, invoke `psk-ios-simulator` on the same build and destination. Exercise loading, failure, retry, dismissal and re-entry. Report device-only checks separately.

When everything is ready, ask yourself **"Would senior iOS engineer approve this?"** If not, iterate until the code meets that standard. Repeat affected phases after fixes.

---

## Phase 8 — Report

Summarize what happened:

- **Logging**: N lines added in M files; any layer left deliberately silent and why
- **Build**: clean / N errors fixed / N warnings fixed
- **SwiftLint**: N violations fixed in M files; list any violations skipped because they were outside modified files
- **Tests**: passed / N failures fixed; any failures left unresolved and why
- **Simulator**: device, OS, flows exercised, observed results and screenshot paths for UI changes
- **Pending user decisions**: any broad fixes that were flagged but not yet approved

Keep the summary short. The user cares about what changed and whether there's anything left for them to act on.

---

## Blast-radius heuristic

Use judgment, but as a rough guide:

- **Fix without asking**: touches 1–2 files, all already modified, change is mechanical (rename, add `guard`, remove unused import).
- **Ask before fixing**: touches 3+ files outside the modified set, changes a public API or protocol, or restructures logic in a shared component.
- When in doubt, describe the fix and ask. It's cheaper to ask once than to reverse an unwanted change.
