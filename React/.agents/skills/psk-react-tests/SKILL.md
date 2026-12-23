---
name: psk-react-tests
description: "Write or debug React interaction tests with Vitest and Testing Library, including route loaders, asynchronous forms, shared stores and browser-only behavior."
---

# Test user-visible React behavior

Adapted from [ECC’s React testing skill](https://github.com/affaan-m/ECC/blob/main/skills/react-testing/SKILL.md). Follow [Testing Library query priorities](https://testing-library.com/docs/queries/about/), [TanStack Query test isolation](https://tanstack.com/query/latest/docs/framework/react/guides/testing) and [Playwright’s browser guidance](https://playwright.dev/docs/best-practices).

## 1. Set up the harness

Test a pure reducer or adapter directly when there is no UI contract. Use component or route tests for state transitions. Reserve real layout, hydration, native focus trapping and canvas geometry for a browser.

Colocate Vitest suites as `*.test.tsx` or `*.test.ts`. Create a shared Testing Library render helper that wraps the UI with the router, locale, design system and query provider.

Use the smallest test that detects the regression. Render a component to test its behavior. Use `renderHook` for a reusable Hook with a public contract. Test pure transformations with input and output assertions. Avoid snapshots of whole screens, private state checks and assertions on render counts.

## 2. Isolate each case

Create a fresh router history and store. Create a client per test and disable retries for deterministic error cases unless retry is the behavior under test. Reset mock handlers, timers, storage and subscriptions. Avoid replacing the component or Hook under test with a mock.

Use MSW to intercept requests at the network boundary. Exercise the real client, query function and component. Keep default handlers in test setup and override individual endpoints in the test. Fail on unexpected network traffic.

```ts
import { afterAll, afterEach, beforeAll } from 'vitest'
import { setupServer } from 'msw/node'

export const server = setupServer()
beforeAll(() => server.listen({ onUnhandledRequest: 'error' }))
afterEach(() => server.resetHandlers())
afterAll(() => server.close())
```

Load this file through Vitest setup. Use `@testing-library/jest-dom/vitest` for DOM matchers and clean up the rendered tree after each case. Create a new QueryClient in the render helper. Set `defaultOptions.queries.retry` to false for error tests.

## 3. Drive behavior as a user

Set up `userEvent.setup()` and await interactions. Prefer role and accessible name, then label. Use `getByRole` for an element that must exist now, `findByRole` for one that arrives and `queryByRole` for absence after an observed transition.

Use `within` to scope repeated names to a specific row or dialog. Query visible text for noninteractive content and use a test ID only when semantics cannot identify the target. Keep assertions inside `waitFor` free of user actions. For disappearance, observe the original element before waiting for its removal.

### Example regression for a failed save

In a component test with the shared providers and MSW server, verify that a rejected edit preserves the draft.

```tsx
it('keeps the draft when the title is rejected', async () => {
  server.use(http.put('/api/items/7', () =>
    HttpResponse.json({ errors: { title: 'Already taken' } }, { status: 422 })
  ))
  const user = userEvent.setup()
  renderWithProviders(<ItemEditor item={{ id: '7', title: 'Old' }} />)
  const title = screen.getByRole('textbox', { name: 'Title' })
  await user.clear(title)
  await user.type(title, 'New')
  await user.click(screen.getByRole('button', { name: 'Save' }))

  expect(await screen.findByRole('alert')).toHaveTextContent('Already taken')
  expect(title).toHaveValue('New')
  expect(title).toHaveAccessibleDescription('Already taken')
})
```

Extend the case to cover retry and duplicate submissions.

1. Render the edit route with a loaded record. Change a labeled field and submit.
2. Hold the response. Assert the pending action cannot send a duplicate write.
3. Resolve with field validation. Assert the alert, associated field error, focus target and preserved value.
4. Correct the field and resolve successfully. Check the next visible state and the submitted value.

## 4. Control time and ordering

Use deferred promises to finish requests in reverse order. Await the second result before releasing the first, then ensure stale content cannot replace it. For debounced work use the runner's timer integration with user-event, advance the actual delay and restore real timers. Avoid mutations inside retrying waitFor callbacks.

## 5. Exercise the browser boundary

Use isolated Playwright contexts with controlled data. Locate controls by role and name, scope to a named region and use retrying locator assertions. For example, after closing a dialog with Escape, assert `await expect(openButton).toBeFocused()`. Exercise real pointer and keyboard events for canvas gestures. Capture a trace on retry and inspect the DOM, requests and console at the failing step.

## 6. Diagnose and verify

Run the specific file or test name with `pnpm exec vitest run path/to/file.test.tsx`. Confirm it was discovered. For failures inspect the accessible DOM, unhandled requests and provider setup. Reproduce the original defect where possible. Run the full suite to catch leaked state, then `psk-react-verify` for production build and browser coverage. Report cases, command results and gaps.
