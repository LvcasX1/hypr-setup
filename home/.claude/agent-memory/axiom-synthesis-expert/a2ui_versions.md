---
name: a2ui package version skew
description: @a2ui/react@0.9.1 depends on web_core ^0.9.2 and markdown-it ^0.0.3 — there is no 0.9.1 of web_core or markdown-it on npm
type: project
---

When pinning `@a2ui/*` packages in axiom-synthesis, the three packages are NOT all at 0.9.1.

- `@a2ui/react@0.9.1`
- `@a2ui/web_core@0.9.2` (no 0.9.1 published)
- `@a2ui/markdown-it@0.0.3` (only 0.0.x line exists)

`@a2ui/react@0.9.1` declares deps `@a2ui/web_core: ^0.9.2` and `@a2ui/markdown-it: ^0.0.3`, so installing react@0.9.1 will resolve to those dep versions.

**Why:** Plans/specs that say "pin all @a2ui to 0.9.1" are wrong because that version doesn't exist for web_core or markdown-it. Use the versions react@0.9.1's package.json declares.

**How to apply:** When installing for the first time or upgrading react, also explicitly pin web_core and markdown-it to versions matching `@a2ui/react`'s declared dep ranges. The exports path `@a2ui/react/v0_9` is the active one.
