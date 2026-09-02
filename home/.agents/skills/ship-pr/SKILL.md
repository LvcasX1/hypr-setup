---
name: ship-pr
description: Use when the user wants to commit changes and open a pull request. Handles short concise commits without co-authoring, fills a structured PR report template from the diff, and creates the PR via gh cli.
---

# Ship PR

## Overview

Commit staged/unstaged changes with short concise messages (no co-author), generate a PR report from the diff, and open the PR via `gh pr create` using that report as the body.

## Steps

### 1. Inspect the diff

```bash
git status
git diff HEAD
git log main..HEAD --oneline   # commits already on branch
```

### 2. Commit rules

- **Short and imperative:** `fix(scope): what changed` — one line, no period
- **No co-author:** never add `Co-Authored-By` trailers
- **One concern per commit** — split unrelated changes into separate commits
- Stage specific files, not `git add -A`

```bash
git add path/to/file.go
git commit -m "fix(invoice): enrich phonecall analysis on get"
```

### 3. Fill the PR report template

Analyze the diff and produce a markdown body following this structure. Write it in the same language as the codebase's primary comments (Spanish for this repo).

```markdown
# Fix / Feat: <título corto>

## Problema
<Qué fallaba o qué faltaba. Una o dos frases concretas.>

## Causa raíz
<Por qué ocurría. Señala archivo, función y línea relevante con un snippet si ayuda.>

## Solución
<Qué se cambió y por qué resuelve el problema. Snippet del código nuevo si es útil.>

## Archivos modificados

| Archivo | Cambio |
|---------|--------|
| `path/to/file` | descripción del cambio |

## Comportamiento esperado post-fix

| Escenario | Antes | Después |
|-----------|-------|---------|
| caso 1 | viejo comportamiento | nuevo comportamiento |

## Impacto
<Alcance del cambio: qué endpoints, colecciones o flujos afecta.>
```

Keep each section concise — no padding, no filler sentences.

### 4. Push the branch

```bash
git push -u origin HEAD
```

### 5. Create the PR

```bash
gh pr create \
  --title "<short imperative title>" \
  --body "$(cat <<'EOF'
<filled PR report markdown>
EOF
)" \
  --base main
```

- Title mirrors the primary commit message
- Base branch is `main` unless told otherwise
- Do **not** add reviewers, labels, or assignees unless explicitly requested

## Common mistakes

| Mistake | Fix |
|---------|-----|
| Adding `Co-Authored-By` trailer | Remove it — never include it |
| `git add .` or `git add -A` | Stage only changed files by name |
| Vague PR title ("update stuff") | Use commit-style imperative title |
| Skipping the report template | Always fill every section — empty sections confuse reviewers |
| Opening PR before committing | Commit first, push, then `gh pr create` |
| Creating PR without pushing | Push with `git push -u origin HEAD` before `gh pr create` |
