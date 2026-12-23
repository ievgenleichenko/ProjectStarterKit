---
name: psk-ios-concurrency
description: "Design or review Swift async work and diagnose isolation errors, Sendable warnings, stale UI updates, actor reentrancy, cancellation and callback races in iOS apps."
---

## 1. Define ownership

Use Swift 6 concurrency checking in application and test code. Isolate views, view models and routers on `@MainActor`. Give each service that owns shared mutable state its own actor. Define actor service protocols with `: Actor`. Do not add lazy or computed properties to service actors.

Identify who starts the work, owns each mutable value, cancels the operation and consumes the result. Mark every suspension between reading and updating state. For a read-only review, give the failure sequence, location, proposed fix and test without editing or running commands.

## 2. Choose isolation deliberately

- Keep UI state and navigation decisions on `@MainActor`. Match the isolation of protocols and their conformers to the real owner. Avoid scattering actor hops across individual property writes.
- Protect shared mutable service state with an actor. Keep related mutations together. Recheck assumptions after an await because another operation may have changed the state.
- Cross isolation boundaries with immutable Sendable values or stable identifiers. Keep managed records on their owning persistence context. For a captured mutable variable, inspect whether an immutable snapshot represents the intended value.
- Use `nonisolated` only for code independent of actor-protected state. Avoid silencing diagnostics with `@unchecked Sendable`, `@preconcurrency` or reduced checking.
- An async function can still perform expensive synchronous work on the UI actor. Measure the blocking step and isolate that work explicitly.

## 3. Own tasks and cancellation

- Await dependent work directly. Use `async let` for a fixed set of independent operations or a task group for dynamic work. Bound simultaneous requests when inputs can grow.
- Choose the task owner according to lifetime. For a SwiftUI appearance load, `.task { await viewModel.loadItems() }` lets SwiftUI manage cancellation. The async method should await the service directly, propagate cancellation and check before publishing late results. A nested unstructured task would have a separate lifetime.
- For a synchronous intent that starts model-owned work, start the task in the model and define when it ends. Avoid detached tasks as a shortcut around actor isolation.
- Store observation task handles on the view model. Cancel on teardown. Capture the stream separately and check weak ownership inside each iteration so a suspended loop cannot retain the screen.
- Follow the architecture guide for actor services. Keep service work on the service's isolation boundary. Avoid forcing a task onto the main actor inside an actor service to work around an isolation error.
- Propagate cancellation to underlying work and check it before committing results. Return nonthrowing service results. Distinguish superseded work from a failure the user needs to see.
- Cancel superseded screen loads and reject stale completions before publishing data, errors or loading flags. Serialize dependent writes. Cancel a shared producer only after its last subscriber leaves.

## 4. Bridge callbacks safely

Prefer native async APIs. For a one-shot callback, use a checked continuation and coordinate success, failure and cancellation through one synchronized completion path. Resume exactly once. Account for cancellation before registration and callbacks arriving after cancellation. Release locks before resuming or calling external code.

For repeated events, use an appropriate async sequence. Choose a buffering policy and detach observers or stop producers on termination. Avoid blocking an executor with semaphore waits.

## 5. Reproduce and verify

Use controlled test doubles and explicit signals from `psk-ios-unit-tests`. Choose cases matching the change.

- If the newest request should win, start load A, then B. Finish B first and deliver a late success or failure for A. Assert that B remains visible. Repeat with A completing while B is pending and check the loading state.
- When dismissal or changing accounts invalidates an operation, deliver a late completion and verify that it cannot update the new screen. For work designed to outlive the view, verify the intended owner receives the result.
- For callback bridges, race cancellation with completion. Verify one terminal result and observer teardown without timing sleeps.

Build with Swift 6 checking and run focused tests. Report the ownership rule, race or diagnostic addressed, checks and remaining gaps. When invoked by a verifier, return to its build and test steps.

Reference material for language and bridging semantics includes [Swift concurrency](https://docs.swift.org/swift-book/documentation/the-swift-programming-language/concurrency/) and [CheckedContinuation](https://developer.apple.com/documentation/swift/checkedcontinuation).
