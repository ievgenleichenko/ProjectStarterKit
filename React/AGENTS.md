# React application

Use the [Rules of React](https://react.dev/reference/rules) for correctness. Prioritize performance work in the order defined by [Vercel’s React Best Practices AGENTS.md](https://github.com/vercel-labs/agent-skills/blob/main/skills/react-best-practices/AGENTS.md). Apply the framework-independent rules below to the React client.

## Rules of React

- Keep components and Hooks pure. Given the same inputs, a render must produce the same UI. Never mutate props, state, Hook arguments, Hook results or values already passed to JSX. Create new objects for updates.
- Render components with JSX. Define component types at module scope so React preserves their identity. Call Hooks directly from components or custom Hooks, at the top level before early returns. Never pass Hooks as ordinary function arguments. React 19’s [use API](https://react.dev/reference/react/use) can run in conditions and loops inside components and Hooks. Keep it outside try/catch blocks.
- Run writes, navigation and notifications caused by a user action in its event handler. Derive filtered lists, totals and validation flags during render. Reserve Effects for synchronization with external systems. Include every reactive dependency and undo subscriptions, timers and connections on cleanup.
- Use stable record IDs as keys. Keep editable drafts separate from server snapshots. Change a subtree’s key deliberately when changing identity must discard its state.
- Enable the recommended [React Hooks ESLint rules](https://react.dev/reference/eslint-plugin-react-hooks). Fix dependency and purity violations at the source. Exercise setup, cleanup and remount under Strict Mode.

## Performance priorities

### 1. Remove request waterfalls

Check synchronous preconditions before starting work. Start independent reads together. Await a result in the branch that consumes it. Start dependent requests as soon as their own inputs are ready.

```ts
const account = fetchAccount(accountId)
const preferences = fetchPreferences(accountId)
const permissions = account.then(value => fetchPermissions(value.role))
const [profile, settings, access] = await Promise.all([account, preferences, permissions])
```

Use parallel queries when regions can fail independently. Place Suspense boundaries around independently loadable regions backed by Suspense-enabled data or lazy components. Keep the surrounding navigation usable.

### 2. Reduce initial JavaScript

- Import from public entry points that allow unused code to be removed. Avoid routing small imports through large re-export modules.
- Split expensive editors, charts and infrequently opened panels with module-level `lazy(() => import(...))`. Keep import paths statically analyzable. Load optional libraries when the feature opens.
- Defer nonessential third-party scripts until after hydration. Preload a costly route on clear intent such as keyboard focus or pointer hover. Verify the effect in the production build and network trace.

### 3. Isolate server-rendered work

For server rendering, keep user-specific caches scoped to one request. Authorize every server operation independently. Run independent reads concurrently and send only fields consumed by the client. Render the same initial markup on the server and client. Read browser-only preferences after hydration.

### 4. Share client requests

Use one TanStack Query client per browser application and a fresh client per server request or test. Share query options between consumers, loaders and prefetches. Centralize the API origin, session handling, CSRF and error mapping in one typed client. Validate JSON at the boundary and invalidate affected queries after writes. Preserve form values on validation errors. Include the account and result-changing inputs in each key. Keep credentials out of keys and browser storage. Deduplicate global event listeners and clean up subscriptions.

### 5. Limit rerenders

- Keep state local. Subscribe to the smallest value the UI displays. Read callback-only data at interaction time. Use a ref for transient values that never affect rendering.
- Use functional updates when the next state depends on the previous value. Pass an initializer function to `useState` for expensive initial work.
- Keep controlled input updates synchronous. Defer expensive dependent UI with `useDeferredValue` or mark nonurgent updates as transitions. Profile before memoizing.

### 6. Reduce rendering work

Keep static markup outside hot render paths. For long lists, measure offscreen rendering and use windowing or CSS containment where appropriate. Write `count > 0 && <Badge />` so zero never appears as a text node. Preserve keyboard navigation and focus when rows mount or unmount.

### 7. Optimize measured JavaScript costs

Index repeated ID lookups with a Map and repeated membership tests with a Set. Avoid sorting an entire collection just to find one extreme. Sort a copy of React-owned data. Batch layout reads separately from DOM writes.

### 8. Keep advanced optimizations local

Use stable subscriptions with current callback values when resubscribing is expensive. Preserve dependency correctness. Capture a representative interaction before and after changing a hot path.

## Component design

Follow [Vercel’s composition patterns](https://github.com/vercel-labs/agent-skills/blob/main/skills/composition-patterns/SKILL.md). Compose shared primitives through children. Give distinct workflows explicit variants. Put shared state and actions in a provider at the common owner of cooperating components. Keep implementation details inside that provider.

Build controls in the design system with semantic tokens and native HTML. Label inputs and icon buttons, associate field errors, preserve visible keyboard focus and restore focus after dismissal. Support zoom, reduced motion, long labels, loading, empty, failure and recovery states.

## Project tooling and workflows

These are project conventions. Use strict TypeScript, ES modules and pnpm. Keep the lockfile under version control. Define `format:check`, `lint`, `typecheck`, `test` (Vitest in run mode), `build` and `test:e2e` (Playwright) scripts.

| Task | Skill |
| --- | --- |
| Component composition, accessibility and performance | `psk-react-ui` |
| JSON requests, query options, invalidation and sessions | `psk-react-api` |
| React Flow nodes, edges, layout and gestures | `psk-react-canvas` |
| Vitest, Testing Library, MSW and browser tests | `psk-react-tests` |
| Final checks, cleanup and reporting | `psk-react-verify` |

## Task completion

When everything is ready, ask yourself **"Would a senior React engineer approve this?"** If not, iterate until the code meets that standard. Run `psk-react-verify` before handoff and repeat affected checks after every fix.
