---
name: testing
description: axiom-synthesis vitest browser test conventions, infra files, and locator API gotchas
metadata:
  type: project
---

axiom-synthesis tests run in a REAL Playwright browser (vitest `browser.provider: playwright()`, chromium), NOT jsdom.

**Fact:** test infra lives in `src/test/`.
- `renderWithProviders.tsx` exports `render(ui)` — wraps in `QueryClientProvider` + bare `ConfigProvider`. It does NOT wrap in antd `<App>`. Pages that call `App.useApp()` must be wrapped manually: `render(<App><Page/></App>)`.
- `makeWrapper.tsx` exports `makeWrapper()` for `renderHook` (fresh QueryClient, retry:false).
- `server.ts` is a custom `TestWorker` patching `globalThis.fetch` through MSW handlers. `worker.use(...)` overrides per-test; `resetHandlers()` in afterEach.
- `handlers/` is a DIRECTORY (index.ts aggregates). Shared mock data exported from `@/test/handlers` (e.g. `mockTenantUsers`).
- `setup.ts` mocks `@tauri-apps/api/core` (`isTauri: () => false`) and `plugin-store`; inits i18n. `vi.clearAllMocks()` in afterEach.

**MSW path matching depends on fetcher baseURL.** `.env` is gitignored; if `VITE_API_URL` is set (e.g. `http://localhost:3001`) the fetcher uses it as axios `baseURL`, so requests go to `http://localhost:3001/...`. MSW handlers are registered with BARE paths (`http.get("/usage")`) which resolve against `location.origin` (vitest browser host) — a different origin → they DON'T match → requests fall through to real fetch → query lands in isError even for "success" handlers (looks like a timeout waiting on isSuccess). FIX lives in `src/test/server.ts` TestWorker: it rewrites the request URL's protocol+host to `location.protocol`/`location.host` before running handlers, so bare-path handlers match regardless of configured API host. Do NOT change `.env`. (If `VITE_API_URL` is empty, baseURL="" and bare paths matched natively — older state.)

**Real browser blocks window.location manipulation.** `Object.defineProperty(window,"location",...)`, redefining `window.location.href`, `vi.spyOn(window,"location","set")`, and even assigning `window.location.href="#hash"` ALL fail ("Cannot redefine property" / reloads the iframe). To test a redirect, route it through a mockable module-level helper (e.g. `payments/utils/subscription.ts` `redirectTo(url)`) and partially `vi.mock` that module: `async (orig) => ({ ...(await orig<typeof import("...")>()), redirectTo: vi.fn() })`. Direct `window.location.href = ...` in prod is an established pattern (also `session/useCases/useSwitchTenant.ts`).

**antd Tabs render only the ACTIVE tab's children.** A button/control inside a non-default Tab is NOT in the DOM until `await getByRole("tab",{name}).click()` switches to it. (UsagePage upgrade button lives in the "Planes disponibles" tab.)

**Disambiguate ambiguous getByText (playwright strict mode).** `getByText` substring-matches; a string appearing in multiple nodes throws "strict mode violation: resolved to N elements". Use `getByRole("heading",{name})` for titles; for antd Badge status text scope via `container.querySelectorAll(".ant-badge-status-text")` + `.map(n=>n.textContent)` `toContain(...)`. `render()` result exposes `container`/`baseElement`.

**Locator API gotchas (vitest-browser / @vitest/browser/context):**
- Available `getBy*`: getByRole, getByLabelText, getByAltText, getByPlaceholder, getByText, getByTitle, getByTestId.
- NO `getByDisplayValue`. To assert an input/textarea value use `getByRole("textbox")` + matcher `toHaveValue(...)` (jest-dom matchers ARE available via @vitest/browser/jest-dom).
- Real interaction: `await locator.fill("text")` dispatches React-compatible events (RHF Controller picks them up). `locator.element().click()` for clicks.
- Assertions: `await expect.element(locator).toBeVisible()`. Count elements: `locator.elements().length`.
- Loading spinner: antd Table renders `.ant-spin`; wait via `vi.waitUntil(() => document.querySelector(".ant-spin") !== null)`.

**Mutation-invalidation test pattern:** build a local QueryClient, `vi.spyOn(qc, "invalidateQueries")`, wrap in QueryClientProvider, mutateAsync, assert `toHaveBeenCalledWith({ queryKey: [KEY] })`. (See tenants/tests/useCases/*.)
