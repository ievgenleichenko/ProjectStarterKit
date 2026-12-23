---
name: psk-react-api
description: "Connect React to JSON APIs, manage TanStack Query server state, and debug mutation, session, cache or stale-response behavior."
---

# TanStack Query and the API client

Adapted from [axross’s TanStack Query development skill](https://github.com/axross/skills/blob/main/skills/tanstack-query-development/SKILL.md) for React Query v5. Apply the official [query options](https://tanstack.com/query/latest/docs/framework/react/guides/query-options), [query keys](https://tanstack.com/query/latest/docs/framework/react/guides/query-keys) and [optimistic update](https://tanstack.com/query/latest/docs/framework/react/guides/optimistic-updates) guides.

## 1. Establish the wire contract

Use one typed HTTP client. Centralize the API origin, route prefix, credentials, CSRF handling and error mapping. Define the HTTP method, request schema, success statuses and body, and error schema for every operation. Pass an AbortSignal through to fetch.

Decode untrusted JSON at the boundary with runtime validators. Distinguish an empty success from malformed data. Normalize transport, cancellation, validation, session expiry, forbidden access and conflict errors into states the screen can act on. Preserve useful server field paths.

Reject failed HTTP responses in the client. Fetch resolves on HTTP errors. A query function must return a defined result or reject. Use a typed null when absence is a valid response. Pass cancellation through without turning it into a user-facing error.

## 2. Define cache identity

Use TanStack Query. Define a key factory for each resource, pass the query signal through the client and coordinate freshness with any router loader. Include every input that changes the result. Never put credentials in keys.

Colocate a pure options factory with each feature. Build the key and query function together. Call no Hooks and start no requests inside the factory itself.

```ts
import { queryOptions } from '@tanstack/react-query'

function itemOptions(accountId: string, itemId: string) {
  return queryOptions({
    queryKey: [accountId, 'items', 'detail', itemId] as const,
    queryFn: ({ signal }) => api.getItem(accountId, itemId, { signal }),
  })
}
```

Use `useQuery(itemOptions(accountId, itemId))` in the component. Pass the same options to `queryClient.prefetchQuery` on navigation intent. Read `.queryKey` from the options for exact updates. Give lists a separate prefix such as `[accountId, 'items', 'list']` followed by normalized filters.

- Start independent queries together. Use `useQueries` for a changing number of resources. Gate dependent reads with `enabled` until the required ID exists.
- Set `staleTime` from the freshness requirement. Use `gcTime` for retention after the final observer detaches. Keep previous data visible during a same-scope background refresh.
- For separately cached pages, check that the key matches the request's normalized filters and pagination. For infinite queries pass successive cursors through `pageParam` and keep infinite entries separate from page entries. Keep editable drafts separate from server snapshots. Avoid displaying previous results across account boundaries.

## 3. Choose the mutation strategy

- Prefer the server response for writes with generated values or validation. Update the affected detail and invalidate lists, counts or related summaries whose membership or ordering may change.
- Before an optimistic update, verify that the local result is predictable. Cancel conflicting reads, snapshot affected entries and reconcile on success. A rollback must preserve later successful edits. Serialize competing writes or identify the mutation that owns the optimistic value.
- For a failed save retain the draft and map validation to controls. Where version conflicts are supported, preserve both versions and show recovery controls. Avoid automatic retries of writes without replay guarantees.

For a server-confirmed save, update the detail from the canonical response and invalidate the list prefix. Returning the invalidation promise keeps the mutation pending through active refetches.

```ts
async function onSuccess(saved: Item) {
  const options = itemOptions(saved.accountId, saved.id)
  queryClient.setQueryData(options.queryKey, saved)
  await queryClient.invalidateQueries({ queryKey: [saved.accountId, 'items', 'list'] })
}
```

For optimistic writes use `onMutate` to await cancellation and capture rollback data. Apply immutable updates, restore only the failed change in `onError`, then invalidate in `onSettled`. Prefer a pending UI row when the speculative result only needs to appear in one view.

## 4. Handle session transitions

At logout, expiry or a supported workspace switch, verify that protected data cannot outlive its scope. Check any persisted cache as well as in-memory entries. Prevent completion callbacks from repopulating old data. A forbidden action can occur in a valid session. Follow the documented response contract before initiating a refresh or sign-out.

## 5. Verify through the client

Use isolated fixtures and a fresh cache. For account switching, finish an old request after the switch and verify that its result cannot replace the new account’s data. For optimistic updates, check a failed mutation with a later successful edit. Exercise direct reload, empty success, invalid payload, validation, denied access and cancellation as applicable. Report which keys were updated and which integration checks ran.
