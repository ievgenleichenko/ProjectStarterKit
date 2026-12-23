---
name: psk-unit-tests
description: "Write ExUnit coverage for Elixir contexts, changesets, plugs and OTP modules."
---

Write unit tests for the specified target: context module, schema, plug, or utility.

## Framework and setup

- Use ExUnit.
- Use `MyApp.DataCase` for tests that need DB access.
- Use `MyAppWeb.ConnCase` for plug tests.
- Use plain `ExUnit.Case` for pure unit logic with no DB or web dependencies.

## Test location and structure

- Place tests in `test/` mirroring the `lib/` source hierarchy.
- Put factories and fixtures in `test/support/`.
- Use Arrange-Act-Assert.
- Each test should verify one behavior or use case.
- Use `async: true` unless the test modifies global state or requires sequential DB access.

## What to test

Test context functions, schema changesets, plugs, helpers, and utility modules. Avoid testing UI templates directly.
Test cross-owner access with a second scoped fixture. Reload persisted state after denied writes. Exercise unique constraints against the database. Use start_supervised! and assert_receive for workers, granting sandbox access when necessary.

## Naming

- Group tests by function with `describe`, such as `describe "create_client/2" do`.
- Test names should describe the scenario, such as `test "returns error when email is blank"`.
- Use `setup` blocks for shared fixtures and avoid duplicating setup inline.

## Mocks and stubs

- Use `Mox` for external service behaviours.
- Define mock modules in `test/support/mocks.ex` and declare them with `Mox.defmock/2`.
- Use `expect/3` and `verify_on_exit!/1` in tests that call mocked functions.
- For HTTP calls through `Req`, use `Req.Test` stubs rather than real network calls.

## Fixtures and factory data

- Define one fixture module per context in `test/support/fixtures/`. Create valid records through context functions.
- Pass a valid `scope` as the last argument in every private context call.

After writing tests, run them:

```bash
mix test path/to/the_test.exs
```

Report the number of tests added, what they cover, and whether they pass.
