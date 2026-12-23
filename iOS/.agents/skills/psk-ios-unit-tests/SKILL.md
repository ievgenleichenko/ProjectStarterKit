---
name: psk-ios-unit-tests
description: "Write unit tests for Swift code in the iOS app. Use this skill whenever the user asks to write, add, or generate unit tests for any Swift class, struct, service, view model, request, helper, or model. Also use when the user says \"test this\", \"cover this with tests\", \"add tests for X\", or points to a file and asks for test coverage. Also use to write unit tests as part of implementing new feature or refactoring."
---

# Write Unit Tests for iOS

## Step 0 - What NOT to unit test

- Views (SwiftUI and UIKit), view controllers and custom views are never unit tested.
- View modifiers are never unit tested.
- Routers are (almost) never unit tested. If they contain complex logic, test that logic in the view model and keep the router simple. If there is a good reason to unit test a router, ask for confirmation.
- Inject protocol doubles for the network, database, file system and hardware. Unit test the service logic without real external dependencies.

## Step 1 — Locate the source

The user may give a file path, a type name, or just a description. Search for the target:
- If a path is given, read it directly
- If a type name is given, use Glob/Grep to find it in `Application/`
- If a description is given, infer the likely file name and search. If unsure, ask.

Read the source file fully. Understand the type's responsibilities, dependencies (constructor parameters / injected protocols), and every public/internal method you need to cover.

## Step 2 — Create or extend the Swift Testing suite

Use `Tests/Unit tests/<mirrored-path>/<TypeName>Tests.swift`. Mirror `Application/Flows/Settings/` in `Tests/Unit tests/Flows/Settings/`. Add the suite, mocks and stubs to the test target. In the examples, `App` stands for the application module.

## Step 3 — Check and create mocks

Construct view models and services directly with protocol doubles. Keep `Modules.shared` and `Services.shared` out of unit test setup.

Look for each dependency's mock in:
```
Tests/Mocks and Stubs/<mirrored-path>/Mock<ProtocolName>.swift
```
The folder structure here also mirrors the main source.

If a mock doesn't exist yet, create it following this pattern:

```swift
import Foundation
@testable import App

final class MockFooService {
    private(set) var didInvokeBar = false
    private(set) var didInvokeBaz = false
    private var stubResult: FooResult?
    private var stubError: (any Error)?

    func shouldSucceed(with result: FooResult) {
        stubResult = result
        stubError = nil
    }

    func shouldFail(with error: any Error) {
        stubResult = nil
        stubError = error
    }

    func reset() {
        didInvokeBar = false
        didInvokeBaz = false
    }
}

extension MockFooService: FooServiceProtocol {
    func bar() async -> FooResult? {
        didInvokeBar = true
        return stubResult
    }

    func baz() async throws {
        didInvokeBaz = true
        if let error = stubError { throw error }
    }
}
```

Key mock rules:
- Track each method call with a `private(set) var didInvoke<MethodName>` flag
- Use `shouldSucceed`/`shouldFail` builder methods to configure stub behavior
- Add `reset()` if the suite reuses the mock across tests
- Use actor-isolated doubles for mutable state shared across tasks. Never use unchecked sendability for unprotected mutable mocks.
- Protocol conformance in a separate extension

For model stubs, add `makeStub()` via `StubProtocol` in a file named `Stub<TypeName>.swift`.

## Step 4 — Determine tags

Define tags in `Tests/Resources/Tags.swift`.

**Primary tag** (pick one based on what's being tested):
- `.models` — data models, Core Data entities
- `.services` — service classes
- `.helpers` — utility/helper types
- `.flows` — view models, coordinators, flow-level logic
- `.requests` — API request/response types

**Specific tag**: define a tag per feature, e.g. `.service.settings`.
```swift
// Inside the matching enum in Tags.swift:
@Tag static var myNewFeature: Tag
```
Then apply both: `@Suite(.tags(.services, .service.myNewFeature))`.

Give every suite both tags.

## Step 5 — Write the test file

New test files use the **Swift Testing** framework:

```swift
import Foundation
import Testing
@testable import App

@Suite(.tags(.services, .service.foo))
struct FooServiceTests {

    private let mockBarService: MockBarService
    private let mockDB: MockDBManager
    private let fooService: FooService

    init() {
        mockBarService = MockBarService()
        mockDB = MockDBManager()
        fooService = FooService(barService: mockBarService, localDatabase: mockDB)
    }

    @Test func fetchItems() async {
        mockBarService.shouldSucceed(with: [.makeStub()])
        let items = await fooService.fetchItems()
        #expect(!items.isEmpty)
        #expect(mockBarService.didInvokeFetchItems)
    }

    @Test func fetchItemsWhenEmpty() async {
        mockBarService.shouldSucceed(with: [])
        let items = await fooService.fetchItems()
        #expect(items.isEmpty)
    }

    @Test func fetchItemsOnNetworkError() async {
        mockBarService.shouldFail(with: URLError(.notConnectedToInternet))
        let items = await fooService.fetchItems()
        #expect(items.isEmpty)
    }
}
```

### Naming rules
- Name the system under test after what it is (`accountService`, `settingsViewModel`) — never `sut`
- Test function name = the function under test (e.g. `@Test func fetchItems()`)
- For edge cases, use a short, descriptive variant: `fetchItemsWhenEmpty`, `fetchItemsOnNetworkError`
- **No underscores**, no `test` prefix, no sentence-style names
- Keep names concise — one or two words beyond the function name is enough
- Don't provide verbose description after `@Test` macro unless absolutely necessary for clarity

### Assertions
- Use `#expect(condition)` for boolean checks
- Use `try #require(optional)` for safe unwrapping
- Add a message string only when the failure reason would be non-obvious: `#expect(flag, "Should be true when X")`
- Force unwraps and crashes are permitted and desirable in the unit tests code

### Style
- **Wrapped calls:** the first argument stays on the opening-bracket line, later arguments align under it, and `)` closes on the last argument's line. Never start an argument on the line after `(`, never start a line with `)` — shorten a long receiver with a local `let` instead.
- **Comments describe the code as written.** No clause about what it is not, what it replaced, what another implementation would do, or why it changed ("rather than…", "instead of…", "used to…"). Keep only the fact that justifies the code; the rest belongs in the commit message.

### Async and timing
- Mark async tests `async`. Add `throws` for throwing calls and `#require`.
- Use a controllable clock for time-sensitive behavior and await explicit completion signals. Never sleep to guess when work finishes.

### Coverage target
Cover without overcomplicating:
1. **Happy path** — the normal successful flow
2. **Main error/failure cases** — obvious things that can go wrong (network error, empty data, missing optional)
3. **Non-obvious edge cases** — boundary conditions, unexpected input combinations, state interactions that are easy to miss

Do not write a test for every possible permutation. Aim for tests that would catch real bugs, not tests that just pad coverage numbers.
Don't test implementation details: the tests should survive refactoring.

## Step 6 — Verify

Use `psk-ios-verify` to run the full test suite and confirm your new tests execute and pass. If you see failures, investigate whether the issue is in the tests or the implementation. Fix as needed until all tests pass reliably. When called from a refactor or verification pass, return to that workflow for the full run.

## Step 7 — Output

Write all files: the test file and any new mocks/stubs. Confirm what was created and where. If you added a new tag to Tags.swift, mention it.
