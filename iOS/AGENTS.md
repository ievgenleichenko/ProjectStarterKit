# iOS application

All new code is Swift 6. Use SwiftUI for views and UIKit for view controllers and navigation.

## Limitations

Never change assistant settings without user confirmation. Ticket access is strictly read-only.

## Commands

Set `SCHEME` to the app's shared scheme. Use the same simulator for each command.

```sh
xcodebuild -scheme "$SCHEME" -destination 'platform=iOS Simulator,name=iPhone 17' clean
xcodebuild -scheme "$SCHEME" -destination 'platform=iOS Simulator,name=iPhone 17' build
xcodebuild -scheme "$SCHEME" -destination 'platform=iOS Simulator,name=iPhone 17' test
```

## Project Structure

```text
Application - source code
    | Core - the core logic of the app
        | API Requests - network requests and responses
        | Database - Core Data model, managed objects and plain Swift models
        | Initializers - entry point into the app
        | Logging - logger
        | Modules - Modules.swift assembles views, view models and routers
        | Services - all the services
    | Custom UI - custom reusable UI components
    | Flows - features of the app; new features go there
    | Helpers - extensions and custom helper types (classes/structs/enums)
Config - info.plist, i18n, assets etc
```

## Architecture

Service-oriented MVVM with a router. Follow `psk-ios-architecture`. Prefer `Modules.shared` for building modules, inject services through `Services.shared` and isolate views, view models and routers on `@MainActor`. Keep user actions synchronous. SwiftUI may await an async view-model method for lifecycle work with `.task { await viewModel.loadItems() }`.

## Persistence

Use Core Data through the main-actor `DatabaseServiceProtocol`. Implement `Ponsomizable` on each managed model. Map attributes with `update(from:)` and `makePlainObject()`. Services own relationships and return plain Swift values to view models. Follow `psk-ios-persistence`.

## Code principles

- Keep units small and focused — one responsibility per type or function
- Don't repeat logic — if a pattern appears more than twice, extract it
- After solving the problem, optimize for the next developer reading it, not the compiler
- Crashing app (e.g. via asserts) is **never** permitted
- When parsing backend params into a model, fail the failable init (`return nil`) only for genuinely required fields. Optional collections default to empty (`items ?? []`) — don't reject the whole model because an optional array is missing or empty.

## Swift Code Style

- Write Swift 6 compatible code
- Use `async/await` for all async operations
- **Never** use force unwraps (`!`), implicitly unwrapped optionals, `as!`, `try!`, `unowned`; unit tests are an exception - crashes are desirable there.
- Prefer value types (structs) over reference types (classes)
- Default everything to `private` (including IBOutlets, IBActions, `@objc` methods); widen only when required
- Organize files with `// MARK: -` sections: `Lifecycle`, `Actions`, `Private`, then protocol conformances in separate extensions
- Group constants in dedicated private/internal extensions marked `// MARK: - Constants`. Don't create `enum Constant`, the constants should be instance or static variables depending on the usage. Only extract a value that is *shared* across 2+ call sites (changing it should change all of them) — a single-use literal (one-off padding, spacing, size, corner radius) stays inline; don't manufacture a named constant per literal.
- There should be an empty line between type declaration and first vars or functions of it. Same for extensions and protocols.
- All stored and computed properties (`let`/`var`, public or private, computed or stored) go BEFORE the init — never scatter a computed property down among the functions. Order: first public (no MARK), then private (no MARK); within each group order by `@Published` first, then computed, then assigned/stored, and among stored properties `let` before `var`. All the functions go below the init: first public (with MARK), then private (with MARK); with public and private, functions can be divided into subcategories if their number justifies that; MARK for subcategories should not have `-`. **SwiftUI `View` types are exempt**: view-producing computed properties (`body` and its view-builder helpers) may live after the init, following the established `stored props → init → body → view helpers` layout.
- Exception to the above is singleton init which should be close to the static `shared` property that creates a single instance
- Use `guard` for early returns; combine multiple optional unwraps into one `guard` where failure handling is identical. When the `guard` condition spans multiple lines, its `else` body is multiline too — even a bare `return`
- Never use shorthand optional binding (`if let self`, `if let last`, `guard let value`); always write the full form (`if let last = last`, `guard let value = value`)
- No `default` case in exhaustive `switch` over enums
- Don't call `private static` helpers from an `init`. Inline the logic, or move it to an extension on the type it operates on (e.g. a `Dictionary` subscript for JSON extraction). Prefer an instance private function elsewhere, but note it's unavailable during `init`.
- Prefer `let` over `var`; `isEmpty` over `.count == 0`
- A named intermediate local is preferred over one dense expression when it names the step for the reader; don't collapse code just because it fits on one line
- Arrays: use `.append()` / `.append(contentsOf:)`, never `+=` or `+`
- Omit `self.` unless required; `else`/`catch` stays on the same line as the closing brace
- Function names prefer verbs: name a method for what it does (`findItem(withLocalId:)`, `makeSyncState()`, `applyChanges(...)`), not as a bare noun (`item(localId:)`). Lookups use `find`, factories use `make`. Computed properties stay nouns, and are reserved for O(1) access — anything that iterates or allocates (mapping, filtering, flattening, building a `Set`) is a function even when it takes no parameters.
- IBActions and selector methods end with `Action` (e.g. `loginAction`)
- IBOutlets are always optional
- Line limit: 150 characters; 4-space indentation
- Documentation comments use `///`, not `/* */`; comment *why* not *what*
- Comments must be concise, added only when necessary, and describe the *current* state of the code — never narrate decisions, past behavior, alternatives considered, or code that doesn't exist yet, and don't reference other files/PRs/commits to explain a line
- A comment states what is true of the code as written. Delete any clause that describes what the code is *not*, what it *replaced*, what a different implementation *would* do, or why a refactor was made — including "rather than X", "instead of X", "X would break Y", "used to X". Keep only the fact that justifies the code:
    ```swift
    // ✗ Writes into the stored row rather than the snapshot the form was opened with: a whole-row
    //   write would roll back the backend's changes, unlike the three methods this replaced.
    // ✓ The backend keeps updating the record while the form is open, so only its own section is written.
    ```
- No `// TODO`/`// FIXME` comments (SwiftLint errors); mark pending work with `#warning("do something")`
- Swiftlint enforces strict rules - see `.swiftlint.yml`
- Do not align code with whitespaces
- **No argument ever starts on the line after `(`, and `)` never starts a line.** When a call or initializer must wrap, the first argument sits on the opening-bracket line, the rest align under it, and `)` closes on the last argument's line. This holds for every call — nested ones, `guard let x = f(…) else`, factory methods, SwiftUI modifiers — no matter how long the receiver is. If it still doesn't fit in 150 characters, shorten the receiver with a local `let`, never by breaking after `(`:
    ```swift
    // ✗
    guard let controller = Modules.shared.makeSettingsController(
        params: params,
        coordinator: coordinator
    ) else { return }

    // ✓
    guard let controller = Modules.shared.makeSettingsController(params: params,
                                                                 coordinator: coordinator) else {
        return
    }

    // ✓ when the receiver is too long for the arguments to fit
    let modules = Modules.shared
    guard let controller = modules.makeSettingsController(params: params,
                                                          coordinator: coordinator) else {
        return
    }
    ```
- Prefer `any Sendable` over `Any` for parameters unless there is a reason to do otherwise

## Logging

Use `Logger.log(_:toCategory:as:)` in `Application/Core/Logging/Logger.swift`. Messages are public in the system log.

- Use one uppercase category per feature across all layers.
- Use `.info` for decisions and navigation, `.debug` for frequent or bulk detail, `.error` for failures and `.critical` for faults.
- Write one sentence ending with a period. Include only safe counts, types and statuses.
- **Never log personal data**, credentials, request bodies or user input.
- Log outcomes, not intentions. A `guard` that silently abandons work needs a line saying why
- Don't log a path that is *supposed* to be dead — a feature-flag guard, an unreachable branch. Logging says something happened; these say the build is configured a certain way, and they only add noise

| Layer | Rule |
|---|---|
| Views | Rarely — only platform callbacks the view owns alone (capture-session delegates, failed `init(coder:)`) |
| View models | Every important decision: user actions that change state, branch outcomes, silent early returns, async results |
| Routers | Only what isn't already covered. A router called from a view model that logged the action stays quiet; one that owns the decision (which destination, "nothing to open") logs it |
| Services | Heavily — inputs, outcomes, failures. Skip what a dependency already logs: log what a response means, such as the number of records returned |
| Coordinators / state machines | Every step transition and every terminal branch |

## Third-party SDKs and cost

Some SDKs bill by usage — scans, calls, sessions, log volume. A one-line settings change can multiply that usage, and tests won't show it. Before changing anything related to third-party functionality, make sure to check how often an SDK runs or reports:

- Find out what the vendor counts as billable. If neither the docs nor the code settle it, ask the user before shipping.
- Keep SDK defaults for rate settings (duplicate filters, sampling, polling intervals) unless the user agrees to the cost. A "small" interval can mean one report per frame.
- Stop or pause the SDK whenever the app would ignore its output. Don't let it run and drop results in app code.
- Log each billable outcome once, so log counts can be compared with the vendor dashboard.

Report changes to third-party functionality and their effect on usage and cost.

## Testing

- **New test files** use the Swift Testing framework (`import Testing`, `@Suite`, `@Test`, `#expect`, `#require`)
- Test files live in `Tests/Unit tests/` mirroring the source path; mocks and stubs live in `Tests/Mocks and Stubs/` with the same mirrored structure
- Every suite needs tags: a primary tag (`.models`, `.services`, `.helpers`, `.flows`, `.requests`) and a specific secondary tag (e.g. `.service.settings`); both are defined in `Tests/Resources/Tags.swift` — add new ones there when needed
- Test function name = the method under test; use a short suffix for edge cases (`fetchItemsWhenEmpty`); no underscores, no `test` prefix
- Cover: happy path, main failure cases, non-obvious edge cases — don't pad coverage

## Task Completion

- When everything is ready, ask yourself **"Would senior iOS engineer approve this?"** If not, iterate until the code meets that standard.
- Before considering any coding task complete, invoke `psk-ios-verify`. Rerun affected checks after every fix.

## Tooling

- Use `psk-ios-simulator` to install and launch the app, drive UI flows, reproduce bugs and capture screenshots.
- Use `psk-ios-architecture`, `psk-ios-concurrency`, `psk-swiftui`, `psk-ios-networking` and `psk-ios-persistence` for implementation.
- Use `psk-ios-refactor` and `psk-ios-unit-tests` for refactoring and coverage. Verification runs `psk-code-simplifier` and `psk-comments-cleanup`.
- Specialist agents cover architecture, refactoring and test writing. Skills are the source of truth.

## Communication

Use simple, concise language. Avoid:
- long complex phrases
- over-complicated sentences
- unnecessary phrases that serve as stitches rather than adding anything substantial to your message
