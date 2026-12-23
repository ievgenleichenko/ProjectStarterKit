---
name: psk-phoenix-auth
description: "Implement or review Phoenix authentication and authorization across cookie sessions, LiveView, bearer tokens, one-time links and tenant switching."
---

## 1. Trace each entry point

Generate account authentication with `mix phx.gen.auth`. Define a scope and pass it to every private context operation. Specify the credential, authentication hook, scope, authorization rule and failure response for each route. Include live navigation, file endpoints and background jobs.

Preserve distinctions between browser redirects, LiveView navigation and JSON error envelopes. An authenticated user can still lack access to the requested membership.

## 2. Establish identity and scope

- **Browser** — Fetch the session and current scope in the browser pipeline. Enable CSRF protection. Renew the session at sign-in. Validate the return destination and preserve only intended session keys.
- **LiveView** — Trace both initial HTTP access and connected mount. Check live_session and on_mount coverage. Reauthorize actions in the context because socket state can outlive a membership change. Review disconnect and subscription cleanup on logout.
- **Bearer or machine client** — Resolve credentials through one server-side token verifier. Keep audience, purpose, expiry and revocation checks consistent across endpoints. Preserve the client’s status and JSON contract.
- **One-time link or code** — Tie redemption to the intended operation and verified identity. Ensure competing attempts cannot both consume it. If multiple memberships are valid, constrain the selection to the verified set before issuing the final session.

## 3. Authorize the resource

Always pass the verified scope as the last argument, as in `Projects.update_project(project, attrs, scope)`. Constrain the lookup by the authorized parent and resource ID together. For nested writes, confirm every supplied child belongs to that parent. Derive ownership fields from the scope. Inspect counts, exports, cached results and PubSub topics for the same boundary.

For apps with membership switching, trace how the server validates the requested destination, replaces scope and handles old subscriptions or outstanding requests. Test the actual switch and revocation contract.

## 4. Verify failure behavior

Use separate scoped fixtures and independent connections. Assert the returned redirect, status or event and the persisted side effects.

| Scenario | Evidence |
| --- | --- |
| Missing, expired or revoked session | Protected operation did not run and client receives the documented failure |
| Valid identity, wrong parent or foreign child | No private fields leak and existing rows remain unchanged |
| Replayed code or simultaneous redemption | At most one successful exchange under the intended contract |
| Membership revoked after mount | A subsequent event is denied and stale subscriptions are removed |
| Successful switch and logout | New scope sees only its records and invalidated credentials stay rejected |

Define helpers in `ConnCase` for tokens, cookies and CSRF. Check the route with protections enabled when fixtures bypass them. Keep credentials and personal values out of logs and examples. Run focused ConnCase, LiveView and context tests as appropriate, then `psk-elixir-verify`.
