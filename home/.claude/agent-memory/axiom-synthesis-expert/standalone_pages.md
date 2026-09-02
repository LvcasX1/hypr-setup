---
name: standalone-pages
description: How to build standalone/public synthesis pages rendered outside the app <Layout/> (e.g. legal pages)
metadata:
  type: project
---

Standalone/public pages in axiom-synthesis are registered as TOP-LEVEL routes in `src/router.tsx` (siblings of `<Layout/>`, not children) and must be fully self-contained.

**Why:** they render outside the app shell, so app-shell-only providers are absent.

**How to apply:**
- Do NOT call `usePageTitle()` — it throws outside `PageTitleProvider` (only in the Layout subtree). Set `document.title` directly in a `useEffect` (restore previous on cleanup).
- Provide your own page shell: centered `max-w-*` container, `min-h-screen overflow-y-auto`, surfaces via Ant CSS vars (`bg-(--ant-color-bg-layout)`, `bg-(--ant-color-bg-container)`, `border-(--ant-color-border)`).
- App root link target is `routes.agent.path` (`/`) — there is no `routes.home`.
- For injected HTML (`dangerouslySetInnerHTML`), Tailwind utilities can't reach children; use a scoped `<style>` block keyed to a class, styled with Ant CSS vars, for light/dark correctness.

**Tests (vitest-browser-react):** wrap pages that use react-router `<Link>` in `<MemoryRouter>` (the shared `render` wrapper in `src/test/renderWithProviders.tsx` provides only QueryClient + ConfigProvider, NO router). Default test language is `es`. Assert on content that renders regardless of i18n (not raw `t()` keys) when the i18n namespace may not be merged yet.
