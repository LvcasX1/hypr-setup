---
name: debug-cobraya-client-flow
description: Use when debugging a CobraYa client case by RUT — fetches client, phonecalls and invoice from MongoDB, then validates the observed behavior against the documented collection flow using the cobraya-context MCP. Triggers on phrases like "debuggea este caso", "analiza el cliente con rut X", "revisa el flujo de cobranza de", "validar flujo de cliente", "por qué este cliente no recibió llamada/email".
---

# Debug CobraYa Client Flow

Trace an individual CobraYa client case end-to-end and validate it against the documented collection flow.

## Overview

This skill runs a deterministic 6-step procedure:

1. Ask for inputs (RUT required, optional focus date).
2. Find the client in `cobraya.clients`.
3. Find all phonecalls for that client in `cobraya.phonecalls`.
4. Resolve the invoices referenced by those phonecalls (via `invoice_id`).
5. Load the relevant flow documentation from `cobraya-context`.
6. Produce a structured report that compares **observed** vs **designed** behavior.

**Core principle:** Never invent data. Every fact in the final report must be traceable to a MongoDB document or to a `cobraya-context` documentation section.

## When to Use

- The user provides or asks about a specific client/RUT in CobraYa.
- The user asks "why was X not called / emailed / charged?".
- The user asks to validate that a case is following the correct flow.
- Debugging a VAPI phonecall outcome, missing action, wrong execution, or stalled status.

**Don't use** when:
- The user wants aggregate metrics or a general dashboard (not a specific case).
- The user is asking about code behavior in general (use code exploration instead).
- There is no MongoDB MCP connection available.

## Prerequisites

Both MCPs must be connected:

- `mongodb-mcp-server` → connected to the `cobraya` database.
- `cobraya-context` → available for documentation queries.

If a required MCP tool returns an error, report it and stop; do not fabricate data.

## Inputs

Always ask for:

- **`rut`** (required) — full or partial. Partial is OK (regex match).
- **`fecha`** (optional) — a focus date (YYYY-MM-DD or a natural phrase). If provided, use it to filter/emphasize events around that date. If absent, analyze the full history.

If the user did not provide the RUT, ask for it before doing anything else. Do not guess.

## Procedure

### Step 1 — Confirm infrastructure

Run these once to confirm connectivity:

```
mcp__mongodb-mcp-server__list-databases
mcp__mongodb-mcp-server__list-collections { database: "cobraya" }
```

Expect to see the collections: `clients`, `invoices`, `phonecalls`, `emails`, `companies`.

### Step 2 — Find the client

Use a regex anchored at the start to tolerate partial RUTs:

```
mcp__mongodb-mcp-server__find
  database: "cobraya"
  collection: "clients"
  filter: { "rut": { "$regex": "^<RUT_INPUT>" } }
  limit: 5
```

From the match, extract and keep handy:

- `_id`, `tenant`, `name`, `rut`
- `contact.email`, `contact.contact_phones[].phone`

If zero matches, stop and report. If multiple, list them and ask which one.

### Step 3 — Find the phonecalls

Prefer filtering by `client_rut` (unique); fall back to `client_name` if the RUT field isn't populated on phonecalls:

```
mcp__mongodb-mcp-server__find
  database: "cobraya"
  collection: "phonecalls"
  filter: { "client_rut": "<RUT_EXACT>" }
  projection: {
    "_id": 1, "date": 1, "contact_phone": 1,
    "invoice_number": 1, "amount": 1, "execution": 1, "invoice_id": 1,
    "analysis.call_status": 1, "analysis.mood": 1,
    "analysis.payment_commited": 1, "analysis.duration": 1,
    "analysis.call_detail": 1, "analysis.observation": 1,
    "analysis.summary": 1, "contact_mode": 1
  }
  sort: { "date": -1 }
  limit: 50
```

If **`fecha`** was provided, additionally run a narrower query around that date (±1 day window) to surface the focused events. Still keep the full list for context.

### Step 4 — Resolve invoices

Collect the distinct `invoice_id` values from the phonecalls. For each, fetch the full invoice document:

```
mcp__mongodb-mcp-server__find
  database: "cobraya"
  collection: "invoices"
  filter: { "_id": { "$oid": "<invoice_id>" } }
```

From each invoice record, capture:

- `state`, `timeline`, `tone`, `amount`, `currency`
- `issue_date`, `due_date`, `started_date`, `commit_date`, `paid_date`
- `status[]` (state transitions)
- `actions[]` (executed actions — filter to types: `started`, `paused`, `canceled`, `payment_phone_asked`, `payment_email_asked`, `positive_call`, `negative_call`)
- `milestones` (esp. `phone_call_attempts`, `last_phone_call_date`, `payment_asked_date`, `payment_commited`, `canceled`, `attention_required`)
- `custom_data` (offers/agreements: `OFERTA_PUT`, `OFERTA_CON`, `CUOTAS_CON`, etc.)

If the invoice has no phonecalls yet (pure email case), also search `emails` by `client_id` or `invoice_id`.

### Step 5 — Load the flow documentation

Determine the mode from the invoice's actions: inspect `actions[].phonecall.contact_mode` or the presence of email vs phone actions. The mode will be one of: `phone_only`, `email_only`, `standard`.

Load the matching flow document plus the shared sections:

```
mcp__cobraya-context__get_documentation
  topic: "arbok/guide"
  section: "arbok/docs/flujo_cobranza_<MODO>.md"

mcp__cobraya-context__get_documentation
  topic: "arbok/guide"
  section: "Timeline de Cobranza"

mcp__cobraya-context__get_documentation
  topic: "arbok/guide"
  section: "Secuencia de Contacto por Etapa"

mcp__cobraya-context__get_documentation
  topic: "arbok/guide"
  section: "Reintento de Llamada"
```

For unknowns, fall back to search:

```
mcp__cobraya-context__search_documentation
  query: "<topic> <mode>"
```

### Step 6 — Build the comparative report

Output **exactly** these sections, in this order:

1. **Cliente** — `_id`, `tenant`, `name`, `rut`, canales de contacto.
2. **Invoices** — tabla con `_id`, `state`, `timeline`, `tone`, `amount`, `due_date`, `started_date`, modo.
3. **Phonecalls** — tabla cronológica (fecha, duración, `execution`, `call_status`, `mood`, `call_detail`, `payment_commited`).
4. **Emails** (sólo si aplica o si el modo es `email_only`/`standard`).
5. **Timeline observado** — por cada invoice, `DaysSince` calculado (desde `IssueDate` si `ontime`, desde `StartedDate` si `overdue`) y etapa esperada.
6. **Validación flujo vs diseño** — tabla con columnas: `Aspecto`, `Esperado (doc)`, `Observado (DB)`, `✓/⚠️/❌`.
   Mínimo validar:
   - `execution` del phonecall coincide con la etapa del timeline.
   - Llamadas en horario 9–19 hrs Chile y días hábiles.
   - Reintentos respetan delay (30 min) y máximo documentado.
   - `milestones` coherentes con los eventos.
   - Transiciones de `status[]` siguen la secuencia válida.
   - `positive_call` / `negative_call` / `attention_required` disparados cuando corresponde.
7. **Hallazgos** — lista de desviaciones, con causas probables (ej. múltiples ciclos `pause→working`, `simulate:true`, flags por tenant).
8. **Acciones sugeridas** — qué revisar, qué reintentar, qué escalar.

### Reglas de reporte

- Si `fecha` fue entregada, resaltar los eventos de ese día al inicio de las tablas.
- Nunca mezclar datos entre invoices distintos — mantener una sub-sección por invoice.
- Si algún dato está vacío, escribir `—`, no inventar.
- Citar siempre el `_id` del documento de referencia para que el usuario pueda verificar.

## Quick Reference — MCP calls

| Objetivo | MCP | Herramienta |
|---|---|---|
| Listar bases | mongodb-mcp-server | `list-databases` |
| Listar colecciones | mongodb-mcp-server | `list-collections` |
| Esquema | mongodb-mcp-server | `collection-schema` |
| Buscar documentos | mongodb-mcp-server | `find` |
| Índice de docs | cobraya-context | `list_documentation` |
| Buscar docs por keyword | cobraya-context | `search_documentation` |
| Obtener sección | cobraya-context | `get_documentation` |

## Quick Reference — Timeline esperado

| Timeline | Días desde base | Ejecución (phone) | Ejecución (email) |
|---|---|---|---|
| Early | 0-12 | — | — |
| ON TIME | 13-31 | `payment_phone_ask_ontime` | `payment_email_ask_ontime` |
| LATE | 32-44 | `payment_phone_ask_late` | `payment_email_ask_late` |
| OVERDUE | 45-60 | `payment_phone_ask_overdue` | `payment_email_ask_overdue` |
| THREAT | 61-74 | `payment_phone_ask_threat` | `payment_email_ask_threat` |
| LAST CHANCE | 75-85 | `payment_phone_ask_lastchance` | `payment_email_ask_lastchance` |
| TOO LATE | 86+ | `attention_required` | `attention_required` |

Base del cálculo: `IssueDate` si `timeline=ontime`, `StartedDate` si `timeline=overdue`.

## Common Mistakes

- **Filtrar phonecalls sólo por `contact_phone`**: un mismo teléfono puede pertenecer a varios clientes. Usar `client_rut` o `client_id`.
- **Usar `"$regex"` sin anclar `^`**: mata el índice y puede matchear RUTs que contengan la subcadena en otra posición.
- **Asumir que todas las llamadas son del mismo invoice**: confirmar el conjunto único de `invoice_id`.
- **Calcular `DaysSince` desde la fecha equivocada**: `overdue` usa `StartedDate`, no `IssueDate`.
- **Marcar desviación sin causa probable**: siempre proponer una explicación (`simulate:true`, pause→working, flag por tenant, error de configuración).
- **Mezclar reportes de varios invoices en una sola tabla**: degrada legibilidad; separar por invoice.
- **Olvidar verificar el modo** (`phone_only` / `email_only` / `standard`) antes de cargar la doc correspondiente.
- **No pedir el RUT cuando falta**: no adivinar a partir del contexto anterior si el usuario no lo confirmó.

## Red Flags — STOP

- El usuario no entregó un RUT → preguntar antes de consultar nada.
- MongoDB devuelve 0 matches → reportar y detenerse (no buscar al azar).
- Hay múltiples clientes que matchean el RUT parcial → listar y preguntar.
- El MCP de `cobraya-context` no responde → reportar; producir la parte de datos igual, pero marcar la validación del flujo como "no verificada".

## Example (forma esperada del output final)

```
### Cliente
- _id: 69c2d864d868d1926025dc6f
- tenant: netpag
- name: MILAGROS GIOVANNA CAMINO
- rut: 22575474-8
- teléfono: +56953628263

### Invoice 69c2d8e5d868d1926025f859
| Campo | Valor |
|---|---|
| state | working |
| timeline | overdue |
| amount | $2.908.654 CLP |
| due_date | 2024-07-11 |
| started_date | 2026-04-16 |
| modo | phone_only |

### Phonecalls (17)
...

### Validación flujo vs diseño
| Aspecto | Esperado | Observado | ✓ |
| execution | payment_phone_ask_overdue | payment_phone_ask_overdue | ✓ |
| horario | 9-19 hrs | todas dentro | ✓ |
| reintentos | max 1 por ciclo | 3-4/día en algunos días | ⚠️ |
...

### Hallazgos
- 3 cancelaciones previas en status[].
- Reintentos >1/día explicables por ciclos pause→working.

### Acciones sugeridas
- Revisar motivo de las pausas automáticas del 2026-04-09 y 2026-04-13.
- Confirmar si `simulate:true` del 2026-03-24 fue intencional.
```
