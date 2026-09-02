---
name: patterns
description: axiom-synthesis confirmed code conventions for hooks, forms, role gating, antd v6 props
metadata:
  type: project
---

**Active tenant ROLE path** (admin gating): `useGetCurrentUser()` returns `CurrentUserResponse { user: User{ id,email,name,tenants:Tenant[] }, tenant: CurrentTenant{ id,name } }`. The current role is:
`currentUserData?.user?.tenants.find(t => t.id === currentUserData.tenant.id)?.role` then `=== "admin"`.
Note: `CurrentTenant` (the `tenant` field) has NO `role` — must look it up in `user.tenants`. (UserTypes.ts `Tenant.role` is `string`.)

**useCase hooks** (`features/<f>/useCases/`): arrow-fn const exports. Query: export `*_QUERY_KEY` string const + `useGet*`. Mutation: import the key const, `invalidateQueries({ queryKey: [KEY] })` in onSuccess. Always `fetcher` from `@/utils/fetcher`. GET/POST/DELETE return `response.data`.

**Forms = react-hook-form + zod** (`@hookform/resolvers/zod`), NOT antd `Form.useForm` (that's the praxis style). Canonical template: `features/projects/components/NewProject.tsx`. Schema factory `(t) => z.object({...})` with `t("…errors…")` messages; `useMemo(() => schema(t), [t])`; `Controller` bridges antd `Input`/`Select`/`Checkbox.Group`; `reset(defaultValues)` on close via `useEffect([open])`. antd `Form.Item` uses `validateStatus`/`help`, not antd `rules`.

**antd v6 (6.1.0) prop renames vs praxis(Semi UI):** `Space orientation="vertical"` (NOT `vertical`); `Alert message`/`description` (NOT `title`); `Card variant="borderless"` (NOT `bordered`). Praxis used Semi UI; porting requires these swaps.

**message/modal:** never static `message.x()`. Use `const { message } = App.useApp();` (`App` from antd). Providers.tsx already wraps app in `<App>`.

**Pages are thin & layout-less:** router wraps pages in `<Layout/>`; page components are just `<div className="h-full overflow-auto"><div className="p-6 max-w-6xl mx-auto">…`. (praxis `BackofficeLayout` is NOT migrated.)

**i18n:** keys in `src/locales/{es,en}.json`, Spanish-first. Scope/option label-keys stored as i18n key strings in types files (not hardcoded), resolved with `t(labelKey)` at render.
