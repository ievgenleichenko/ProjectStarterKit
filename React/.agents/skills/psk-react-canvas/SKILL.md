---
name: psk-react-canvas
description: "Implement and debug React Flow nodes, selection, movement, connection validation and viewport behavior."
---

# React Flow

Adapted from [framara’s React Flow skill](https://github.com/framara/react-flow-skill/blob/main/SKILL.md) for React Flow v12. Follow the maintainer guides for [controlled interactions](https://reactflow.dev/learn/concepts/adding-interactivity), [handles](https://reactflow.dev/learn/customization/handles), [performance](https://reactflow.dev/learn/advanced-use/performance) and [testing](https://reactflow.dev/learn/advanced-use/testing).

## 1. Set up a controlled graph

Import from `@xyflow/react` and include its stylesheet. Give the parent a measurable width and height. Define node and edge type maps at module scope. Render the node type string that matches its registry key.

```tsx
import { ReactFlow, addEdge, useEdgesState, useNodesState } from '@xyflow/react'
import type { Edge, Node } from '@xyflow/react'
import '@xyflow/react/dist/style.css'

function Diagram({ initialNodes, initialEdges }: { initialNodes: Node[]; initialEdges: Edge[] }) {
  const [nodes, , onNodesChange] = useNodesState(initialNodes)
  const [edges, setEdges, onEdgesChange] = useEdgesState(initialEdges)

  return (
    <div style={{ width: '100%', height: '70vh' }}>
      <ReactFlow nodes={nodes} edges={edges} onNodesChange={onNodesChange}
        onEdgesChange={onEdgesChange}
        onConnect={connection => setEdges(current => addEdge(connection, current))}
        fitView />
    </div>
  )
}
```

This minimal example accepts connections using the library defaults. Apply the domain validation below before committing editable graph changes. The initial arrays seed local state once. Reconcile subsequent server updates by ID.

Use React Flow. Map each domain node and edge to a stable renderer ID. Keep the domain ID in typed data. Register stable node and edge renderers outside the component. Keep decoration-only elements out of domain selection.

The canvas owns viewport and drag previews. Its parent owns the selected domain ID and pending edits. Persist domain changes through the API client. A viewport change or selection must never trigger a save.

## 2. Implement the handlers

Use controlled nodes and edges. Apply the following rules to each interaction.

| Interaction | Required behavior |
| --- | --- |
| Initial fit and viewport | Fit once on first layout. Restore saved viewport without overriding subsequent user movement. |
| Node changes | Apply position and selection changes by ID in a batch. Commit moves on drag end. |
| Click, double-click and keyboard | Separate selection from opening. Provide a keyboard equivalent for each action. |
| Pane and edge selection | Clear selection on pane click. Resolve edge selection to the domain ID. |
| Connection | Share one validator for preview and commit. Validate endpoint IDs, handles, permissions and domain constraints. |

Set explicit permissions for dragging, connection, reconnection, deletion, multi-selection and zoom. Check the difference between browsing, moving a visual node and mutating the underlying graph. Derive duplicate-link, cycle and deletion behavior from the product contract.

### Custom nodes and handles

- Put `nodrag` on inputs, buttons and selects. Add `nowheel` to scrolling panels so wheel gestures stay inside them.
- Give handles of the same kind distinct IDs. Preserve the source and target handle IDs on each edge. Hide handles with opacity or visibility so their dimensions remain measurable.
- Call the updater returned by `useUpdateNodeInternals()` after the DOM reflects a change to handle count or position.
- Use immutable node, edge and nested data updates. Subscribe to selected IDs directly. Avoid subscribing a toolbar to every position change during a drag.

## 3. Preserve ownership during updates

Merge fresh data by stable ID. Keep the active drag preview separate from the last saved position. On save failure, preserve the pending edit and expose retry or discard. Clear selection when the selected record disappears.

Use `screenToFlowPosition` when translating an external pointer position. Check zoom, scrolling and offsets. Avoid transforming coordinates that the library has already converted.

## 4. Measure and verify

For an empty canvas check parent dimensions, stylesheet import and node types first. For missing edges check endpoint IDs, handle measurements and whether nodes have finished layout.\n\nInspect node and edge renderer identities and store subscriptions. Compare a representative interaction before and after performance changes. Check which components rerender and whether a gesture triggers unexpected network requests.

Test selection, movement, connection validation and rejected writes. Use Playwright for zoom, drag, keyboard navigation, read-only interactions, viewport restoration and reload.
