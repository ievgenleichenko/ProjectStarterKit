---
name: psk-react-ui
description: "Build or review React interfaces, responsive layouts and accessible forms. Use for component composition, state ownership, keyboard interaction and rendering regressions."
---

# React components and performance

Apply [Vercel React Best Practices](https://github.com/vercel-labs/agent-skills/blob/main/skills/react-best-practices/SKILL.md) in impact order and [Composition Patterns](https://github.com/vercel-labs/agent-skills/blob/main/skills/composition-patterns/SKILL.md) when designing component APIs. Use React’s [Effect guidance](https://react.dev/learn/you-might-not-need-an-effect) to separate rendering from synchronization.

## 1. Design the screen

Define the primary action and information hierarchy. Build reusable controls, typography and semantic tokens in the design system. Compose feature screens from these primitives. Share typed query options between Hooks, prefetches and route loaders.

Define loading, empty, read-only, partial failure and recovery states. Decide which inputs survive refresh, back navigation and a resource change.

## 2. Assign ownership

| Value | Owner | Failure to check |
| --- | --- | --- |
| Shareable route, selected record or filter | Router or URL | Back navigation restores a different selection |
| Loaded server records | TanStack Query | A local copy diverges after mutation |
| Unsaved changes | Editor or form owner | A background refresh silently replaces input |
| Transient disclosure or focus | Nearest control or container | Remount loses keyboard position |
| Derived display values | Pure render calculation | An effect displays stale data for one render |

Keep Hooks unconditional and render pure. Put user-triggered writes in handlers. Reserve effects for synchronization with external systems. Pair registrations with cleanup and verify remounting. Use stable record keys and reset a subtree deliberately when its identity changes.

## 3. Compose and style

### Design component APIs

- Split workflows with different actions into named variants. Avoid a growing matrix of mode flags such as `isCreating`, `isEditing` and `isReadOnly`.
- For related controls, use compound components under one provider. Give the provider a small typed interface for state, actions and metadata. Keep data fetching and storage private to the provider.
- Use children for layout slots. Use render callbacks only when the caller needs a value from the child to render content.

For example, the editor owns the draft, while each screen chooses its actions. The footer can be a sibling of the form fields.

```tsx
<Editor.Provider initialValue={record}>
  <Editor.Fields />
  <Editor.Footer>
    <CancelEdit />
    <SaveChanges />
  </Editor.Footer>
</Editor.Provider>
```

Keep the provider above both consumers. Changing a draft must never reset unrelated state or recreate the component type.

### Make controls accessible

Use design-system components and semantic tokens. Add a reusable variant where behavior or visual semantics recur. Keep isolated layout decisions near their owner. For comparison screens, use labels or shape alongside color to distinguish current and proposed values.

Use native form, button and link semantics underneath components. Name icon-only actions. Ensure keyboard activation and visible focus. When opening a dialog, choose initial focus and a safe return target if the trigger disappears. Keep overlays usable at zoom and with reduced motion.

## 4. Handle a complete interaction

For an edit form, preserve the user's input through validation and network failure. Associate the field label, hint and error via stable IDs. Summarize multiple errors, mark invalid fields and move focus to the first actionable problem. Explain permission or conflict errors separately. Prevent repeated submissions while a write is pending and enable retry after a failure.

Inspect large lists and high-frequency interactions for broad state subscriptions and repeated transformations. Profile before memoizing. On prerendered routes keep initial markup deterministic and attach browser-only behavior after hydration.

## 5. Review performance in order

1. **Requests** — In the network trace, find reads that wait for unrelated responses or for a child to mount. Start independent work at the route boundary. Prefetch with the same query options as the screen.
2. **Bundle** — Verify a heavy editor or chart is absent from the initial route chunk until needed. Declare lazy imports once outside the component. Keep a stable fallback size and an error boundary for failed chunks.
3. **Rendering** — Profile a slow interaction. Subscribe to a derived boolean when that is all the UI renders. Split unrelated effects, use functional state updates and remove effects that only mirror props.
4. **Input latency** — Keep the input controlled by its immediate value. Defer the expensive result subtree. A deferred render does not debounce network traffic.

```tsx
const [term, setTerm] = useState('')
const deferredTerm = useDeferredValue(term)

return (
  <>
    <label>Search <input value={term} onChange={event => setTerm(event.target.value)} /></label>
    <Results query={deferredTerm} />
  </>
)
```

For expensive local results, memoize the profiled `Results` subtree so it can skip work while the deferred term stays unchanged.

## 6. Verify

Use `psk-react-tests` for interaction coverage. Inspect narrow and wide screens, long translations, keyboard-only use, zoom, empty results and delayed responses. Check direct navigation and refresh for hydration warnings. Run `psk-react-verify` and distinguish browser observations from DOM test results.
