---
name: psk-unit-tests
description: "Write or update unit tests for the specified code. Use to add test coverage for any testable contexts, schemas, or modules."
---

Write unit tests for the specified target: context module, schema, plug, or utility.

## Framework and setup

- Use ExUnit.
- Use `<Project_name>.DataCase` for tests that need DB access.
- Use `<Project_name>.ConnCase` for plug tests.
- Use plain `ExUnit.Case` for pure unit logic with no DB or web dependencies.

## Test location and structure

- Place tests in `test/` mirroring the `lib/` source hierarchy.
- Put factories and fixtures in `test/support/`; prefer existing helpers in `test/support/fixtures/`.
- Use Arrange-Act-Assert.
- Each test should verify one behavior or use case.
- Use `async: true` unless the test modifies global state or requires sequential DB access.

## What to test

Test context functions, schema changesets, plugs, helpers, and utility modules. Avoid testing UI templates directly.

## Naming

- Group tests by function with `describe`, such as `describe "create_client/2" do`.
- Test names should describe the scenario, such as `test "returns error when email is blank"`.
- Use `setup` blocks for shared fixtures and avoid duplicating setup inline.

## Mocks and stubs

- Prefer `Mox` for external dependencies.
- Define mock modules in `test/support/mocks.ex` and declare them with `Mox.defmock/2`.
- Use `expect/3` and `verify_on_exit!/1` in tests that call mocked functions.
- For HTTP calls through `Req`, use `Req.Test` stubs rather than real network calls.

## Fixtures and factory data

- Use existing fixture helpers in `test/support/fixtures/`; add new helpers there when testing a new schema.
- Always scope context calls with a valid `scope`.

After writing tests, run them:

```bash
mix test path/to/the_test.exs
```

Report the number of tests added, what they cover, and whether they pass.
