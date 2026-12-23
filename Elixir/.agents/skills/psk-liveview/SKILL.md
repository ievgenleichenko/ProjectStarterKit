---
name: psk-liveview
description: "Build and debug Phoenix LiveView screens, HEEx design-system components, forms, streams, uploads, hooks and reconnect behavior."
---

## 1. Follow the lifecycle

Define the route, browser pipeline, `live_session` and `on_mount` authorization hook. Pass `@current_scope` and `@flash` to `Layouts.app`. Keep page composition in a colocated `.html.heex` template and reusable UI in function components.

Map initial HTTP render, connected mount, URL patches and reconnect. Use handle_params for URL-derived state, validate identifiers and reset data when the parent changes. Guard subscriptions with connected?/1 and remove old subscriptions on scope changes. Keep non-repeatable writes out of mount.

## 2. Compose with the design system

Use design-system fields, buttons, typography and layout primitives. For new product UI, prefer shared design-system controls and avoid generated `CoreComponents` inputs and buttons. Leave existing controls in place unless the task calls for changing them. Use `<.icon>`, `<.form>` and `<.inputs_for>` for icons and form structure.

When a variant is missing, extend the shared component library. Preserve field names, errors, label associations, stable IDs, disabled states and forwarding of event and accessibility attributes. Update the component catalog. Use a stateful LiveComponent only when independent lifecycle or event ownership warrants it.

## 3. Handle the edit cycle

1. Load the resource through its scoped context and assign a form with `to_form/2`. Use `<.form>` and `<.inputs_for>` for structure. Pass `@form[:field]` to the design-system control.
2. On change rebuild the changeset from submitted values with the intended validation action. Keep partially entered values and display errors at the right stage.
3. On submit call the scoped context again. Handle revoked access, stale data and constraint errors without replacing the user's draft with an old snapshot. For duplicate-prone writes enforce the invariant at persistence time.
4. On success update the affected row. Use `push_patch` within the same LiveView and `push_navigate` to change LiveViews in the same live session. Keep flash, focus and modal state consistent.

## 4. Bound collections and external work

- Use LiveView streams for growing collections. Small, bounded collections may use regular list assigns.
- Pair `phx-update="stream"` with a stable container ID and generated child IDs. Reset when filters change. Maintain counts separately. Reinsert a row when a changed assign affects its rendering.
- For late task results validate the current resource and filter before applying updates. Ignore stale messages from the previous subscription.
- Set upload limits and permitted types. Handle progress, cancellation and invalid entries. Consume completed files only after validation. Define cleanup for storage success followed by database failure.
- Give hooks unique IDs and release event handlers on destruction. Restrict DOM ownership to the intended subtree. Preserve server updates outside it.

## 5. Test the transitions

Use LiveViewTest with stable selectors, `element`, `form`, `render_change` and `render_submit`. Assert validation, preserved values, persisted success and denial after access changes. For streams exercise filter reset, delete and duplicate delivery. Check actual browser focus, hooks, reconnect and file selection when relevant. Run `psk-elixir-verify` and state any browser-only gaps.
