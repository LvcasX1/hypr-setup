---
name: a2ui v0.9 renderer quirks
description: Non-obvious A2UI v0.9 React renderer behaviors learned implementing the inference→client surface bridge
type: project
---

A2UI v0.9 client-side rendering quirks — verified against `@a2ui/react@0.9.1` + `@a2ui/web_core@0.9.2`:

1. **Root id is hardcoded to `"root"`.** `A2uiSurface` from `@a2ui/react/v0_9` always renders the component with id `"root"` (`DeferredChild surface={s} id="root" basePath="/"`). If your inference service emits arbitrary `root_id`, you must rename that component's id to `"root"` before passing it through `MessageProcessor`.

2. **No `Markdown` primitive.** v0.9 has only `Text` (with simple markdown support). Convert any `Markdown` component (e.g., from inference output) to `Text` with `props.text` set to the original `props.content` during JSON→SurfaceModel translation.

3. **`MessageProcessor` API**: takes an array of catalogs (`new MessageProcessor([catalog])`), not a single one. Surfaces accessed via `processor.model.getSurface(id)` or `processor.model.surfacesMap`. Not via `processor.getSurfaces()`.

4. **`createSurface` schema fields** are `surfaceId` + `catalogId` (not `id` + `root`). There is no separate root-id field at the message envelope level.

5. **`updateComponents.components[]` is flat-passthrough**, not `{props, children}`. Shape: `{ component: "Text", id: "c1", text: "...", variant: "h1", ... }`. Children for layout components (`Row`/`Column`/`List`) is the top-level `children: string[]` field; `Card`/`Button` use `child: string` (single id); `Tabs` uses `tabs: [{title, child}]`.

6. **`A2uiSurface` React component takes only `surface` prop**, no `catalog` prop — the catalog is bound via the surface model.

7. **basicCatalog id literal**: `"https://a2ui.org/specification/v0_9/basic_catalog.json"`.
