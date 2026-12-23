---
name: psk-ios-refactor
description: "Refactor Swift code in the iOS app. Use this skill whenever the user asks to refactor, extract, rename, reorganize, clean up, restructure, or improve the design of any Swift code. Also use when the user says \"this is too big\", \"split this file\", \"extract this into a service\", \"move this logic\", \"this code smells\", \"too many responsibilities\", \"rewrite in Swift\" or points to code and asks for structural improvements \u2014 even if they don't use the word \"refactor\". Handles all scales: extract a method, rename a type, split a large file, or migrate a module to a new architectural pattern."
---

# Swift Refactoring

A four-phase workflow for refactoring Swift code safely and consistently in the iOS app.

---

## Phase 1 — Understand

Before proposing anything:

1. Read every affected file in full — don't skim.
2. Grep for all callers and consumers of the code being changed so you know the blast radius.
3. Build a mental map: what does this code currently do, what's wrong with it, and what must remain unchanged after the refactor.

---

## Phase 2 — Plan

Write a refactoring plan and **present it to the user before touching any code**. Wait for explicit approval unless this plan is already approved.

A good plan answers:

- **What changes** — list each file and the specific types/functions being added, moved, renamed, or deleted.
- **Why** — be concrete. "Removes the same nil-check duplicated in 4 call sites" is useful. "Cleaner" is not.
- **Risk** — which callers need updating, whether any observable behavior changes, whether thread-safety or access control is affected.
- **Tests** — does existing test coverage touch this code? Will the refactor invalidate any tests? Are new tests needed?

Do not begin Phase 3 until the user approves.

---

## Phase 3 — Execute

Run the affected tests before editing. Cover untested behavior with characterization tests. Record baseline failures separately.

Apply changes in dependency order (dependents after their dependencies). Follow these conventions:

Apply the **Swift Code Style** and **Code principles** sections of the iOS application guide in full. Two rules are broken most often in refactors — check every line you touch against them:

- **Wrapped calls:** the first argument stays on the opening-bracket line, later arguments align under it, and `)` closes on the last argument's line. Never start an argument on the line after `(`, never start a line with `)` — shorten a long receiver with a local `let` instead.
- **Comments describe the code as written.** No clause about what it is not, what it replaced, what another implementation would do, or why it changed ("rather than…", "instead of…", "used to…"). Keep only the fact that justifies the code; the rest belongs in the commit message.

### Architecture (MVVM + Services)
- **Services**: single responsibility, protocol + implementation, accessed via `Services`
- **ViewModels**: `@MainActor`, all business/formatting/localization logic lives here
- **Views / ViewControllers**: thin — delegate all logic to the ViewModel
- **Routers**: `@MainActor`, navigation only
- All modules assembled through `Modules`
- Always prefer composition over inheritance; use protocols and extensions to share behavior instead of base classes; treat this as strong recommendation, but not a non-negotiable rule

---

## Phase 4 — Verify

1. **Self-review the changes**: ask yourself "Would senior iOS engineer approve this?" If not, iterate until it meets that standard.
2. If the refactored code had no unit tests, or if the refactor changed behavior, invoke the `psk-ios-unit-tests` skill to add coverage before considering the task done.
3. Invoke the `psk-code-simplifier` skill on the changed files.
4. Invoke the `psk-comments-cleanup` skill on the changed files.
5. Invoke `psk-ios-verify` skill to validate your work.
6. Report: what changed, test outcome, and any follow-up work the refactor surfaced.

---

## Common Patterns

### Extract a service
- Define a protocol; implement it as a class or actor
- Register in `Services`; inject via init in all consumers
- Old inline logic is deleted; call sites use the injected service
- Tests mock the protocol, not the implementation

### Extract a method
- New `private` method on the same type; `static` if it's stateless and has no `self` dependency
- Update all call sites before deleting the old inline code
- Name the method after its intent, not its implementation (`loadCachedSession`, not `getCoreDataObject`)

### Split a large file
- One primary type per file; filename matches the type
- Shared helpers or extensions that don't belong to any single type go in a `TypeName+Functionality.swift` file (e.g. `View+Animations.swift` for SwiftUI view extensions related to animations)
- Protocol conformances that are long enough to be distracting, or are adopted by several types, move to their own `ProtocolName.swift`

### Rename a type or function
- Rename the declaration first, fix compile errors at call sites next
- Update test suite/file names if they reference the old name
- Search for the old name in string literals: log messages, error descriptions, analytics event names
