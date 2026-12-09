---
name: d2-skill
description: Use when user requests or mentions D2 diagrams, d2lang, architecture diagrams, sequence / class / ER / state / flowchart / C4 diagrams, or diagrams-as-code that should be rendered to SVG / PNG
license: MIT
compatibility: Needs the `d2` CLI (https://d2lang.com). PNG export additionally uses `rsvg-convert` or ImageMagick when d2's own PNG export is unavailable.
metadata: {"openclaw":{"requires":{"bins":["d2"]},"emoji":"🧩","os":["darwin","linux","win32"]},"hermes":{"tags":["d2","d2lang","diagram","flowchart","sequence","class","architecture","er"],"category":"design","requires_tools":["d2"],"related_skills":["plantuml-skill","drawio"]},"author":"mischu72","version":"1.0.0"}
---

# D2 Diagram Skill

## Overview

Generate `.d2` diagram files and export them to SVG, PNG or TXT using **`d2render`** — a small wrapper around the local `d2` CLI that is bundled with this skill (`scripts/d2render`).

**Format:** `.d2` (D2 text)
**Renderer:** `scripts/d2render` (wraps `d2`)
**Output:** SVG, PNG, TXT (ASCII art)
**Diagram types:** architecture / component, sequence, class, ER (SQL tables), flowchart / activity, state, C4, grids, multi-board (layers / steps)

## When to Use

**Explicit triggers:**
- "d2 diagram", "d2lang", "sequence diagram", "class diagram", "architecture diagram"
- "ER diagram", "database schema", "flowchart", "state machine", "C4"
- "visualize", "draw", "diagram", "architecture chart"

**Proactive triggers:**
- Explaining a system with 3+ interacting components
- Describing API flows, authentication sequences, message passing
- Showing class hierarchies, database schemas, or ER models
- Illustrating state machines or lifecycle flows

**When NOT to use it — route elsewhere:**
- Strict, standardized UML notation (activity forks, use-case diagrams, timing, deployment) → **plantuml**.
- Bar / line charts, Gantt charts, mind maps → a charting tool or **plantuml** / **mermaid**.
- General quick diagrams that must render inline in GitHub Markdown → **mermaid**.
- Freeform, pixel-exact or hand-drawn diagrams → **drawio**, **excalidraw** or **tldraw**.

## Modes

Once triggered, route by what the user actually wants — then run the shared render loop (Steps 5–9):

| Mode | The user wants… | Entry point |
|---|---|---|
| **Generate** (default) | a diagram from a text description | Steps 1–9 below |
| **Refine** | to change an existing diagram | load its `.d2`, apply the minimal edit (Step 8), re-render (Steps 5–7) |
| **Review** | to know whether an existing diagram is readable / correct | run the Step 7 vision self-check on the image |
| **Convert** | to turn PlantUML / Mermaid into D2 | redraw idiomatically (see **Converting from PlantUML / Mermaid**), then Steps 4–9 |

## Prerequisites

```bash
d2 --version || curl -fsSL https://d2lang.com/install.sh | sh -s --
# optional, only for PNG when d2's own PNG export is unavailable:
rsvg-convert --version || magick --version || convert --version
```

`d2` renders SVG and TXT without any further dependency. Its built-in PNG export needs a headless Chromium which d2 offers to download interactively — `d2render` never answers that prompt and instead rasterizes the SVG with `rsvg-convert` (preferred) or ImageMagick.

## Workflow

### Step 1: Check `d2render` is available and working

`d2render` lives in this skill's `scripts/` folder. Call it with its full path (`<skill-dir>/scripts/d2render`), or put it on the `PATH`.

```bash
echo 'A -> B' | <skill-dir>/scripts/d2render | grep -q '│ A' && echo "works"
```
should return "works".

#### d2render command

`d2render -h` gives you:

```log
Usage: d2render [-f input.d2] [-o output.<type>] [-t <type>] [-l <layout>] [-- <extra d2 args>]

  -f <file>    read D2 source from <file> (default: STDIN)
  -o <file>    write result to <file>; its extension selects the output
               type (default: STDOUT)
  -t <type>    output type: one of svg, png or txt; takes precedence over the
               extension of -o (default: txt)
  -l <layout>  layout engine: dagre, elk or tala (default: $D2_LAYOUT or dagre)
  -c           check only: validate the source, render nothing
  -h           show this help

  Everything after `--` is passed to `d2` unchanged (e.g. -- --sketch --pad 20).

Examples:
  d2render -f diagram.d2 -o diagram.svg
  cat diagram.d2 | d2render -t png > diagram.png
```

It validates the source, renders it, and checks the produced bytes (non-empty, real SVG / PNG). Any failure → non-zero exit code and the d2 error (`file:line:col: message`) on stderr. Details: [`references/rendering-backends.md`](references/rendering-backends.md).

### Step 2: Pick Diagram Type
Choose the most appropriate D2 construct (see **Diagram Types** below).

### Step 3: Generate .d2 File
Write the D2 source file. Follow the **House Style** rules — they prevent almost all compile errors.

### Step 4: Layouting

Rearrange the diagram according to the following rules:
  * elements with no / less incoming dependencies are declared first
  * elements with many incoming dependencies are declared last
  * elements are ordered by chains (declare `a`, then `b`, then `c` for `a -> b -> c`)
  * pick `direction: down` for hierarchies / layers, `direction: right` for pipelines and flows
  * inheritance points "up": declare parents first, write `Child -> Parent` with a hollow triangle arrowhead, and use `direction: up` when the diagram is mostly a hierarchy
  * composition points "right": in mixed diagrams prefer `direction: right` so whole → part reads left to right
  * group related nodes in containers (`group: Label { ... }`) instead of relying on the layout engine
  * sequence diagrams: lifeline order is the **declaration order** — declare all actors at the top in the desired left-to-right order
  * layout engine: `dagre` (default) for most diagrams; `elk` for many containers, dense graphs or `sql_table` column links; `tala` only if `d2 layout` lists it

### Step 5: Export

Export to SVG (recommended), PNG or TXT — unless the user names the output format explicitly. See [`references/rendering-backends.md`](references/rendering-backends.md).

```bash
<skill-dir>/scripts/d2render -f diagram.d2 -o diagram.svg
```

For a quick syntax / structure check render to TXT (`d2render -f diagram.d2`): it fails fast with the exact error line. TXT does not render every shape well (SQL tables, classes) — it is a check, not a deliverable.

Note: `d2 validate` alone is **not** sufficient — it accepts unknown shape names that only fail at render time. Always render.

### Step 6: Validate & self-correct (loop — do NOT skip)
`d2render` already treats the export as **failed** when:
- the exit code is non-zero (compile error is printed as `file:line:col: message`)
- the file is empty
- the bytes aren't a real image (SVG must start with `<?xml` / `<svg`, PNG must carry the PNG signature)

On failure: read the error, fix the flagged `.d2` line (see **Common Mistakes**), then re-run Step 5. **Repeat up to 3 times.** If a targeted line fix doesn't clear it, degrade in this order, re-rendering after each step — stop as soon as it renders:

1. remove exotic shapes → plain rectangles (no `shape:`)
2. strip `classes`, `style.*` and `vars.d2-config` (render plain first)
3. remove markdown (`|md ... |`) labels, notes and icons
4. simplify labels, wrap them in `"…"`
5. reduce edges
6. switch to a simpler diagram type rather than forcing the current one

For a per-diagram-type error catalog, read [`references/troubleshooting.md`](references/troubleshooting.md). If it still fails after 3 tries, stop and show the user the raw d2 error — do not claim the diagram was produced.

### Step 7: Self-check (vision)

The Step 6 loop only proves `d2` returned a **valid image** — not that the diagram is **readable**. After it renders, use the agent's vision capability to read the PNG (render a PNG copy for yourself if the deliverable is SVG) and catch what auto-layout can't prevent:

| Check | What to look for | Fix |
|---|---|---|
| Label truncation / overlap | Text clipped, labels sitting on lines or boxes | Shorten the label, break with `\n`, or move detail into a `tooltip` |
| Cramped / overlapping containers | Boxes touching, container titles crossed by edges | Regroup containers, try `-l elk`, or split into `layers` |
| Wrong orientation / aspect | Thin strip (> 3:1), far too wide or tall | Don't just flip `direction`: merge stages, put unordered peers in a `grid-columns` container, or split into `layers` |
| Edge spaghetti | Many relations crossing | Reorder declarations, group in containers, try the other layout engine |
| Title rendered as a box | `title: Foo` drawn as a rectangle | Give it `shape: text` and `near: top-center` |
| Missing arrow ends | Crow's-foot / source arrowheads not drawn | Use `<->` — `source-arrowhead` is ignored on `->` |
| Empty boxes in PNG | Markdown / LaTeX labels missing after rasterizing | `rsvg-convert` can't draw `foreignObject` — use plain `"line1\nline2"` labels for PNG |
| Wrong diagram type | Type doesn't suit the content | Switch type (sequence, sql_table, grid, …) |
| Low contrast | Text blends into the fill | Lighter fill or set `style.font-color` |

- Max **2 self-check rounds** — if issues remain after 2 fixes, show the user anyway.
- **Re-render (Step 5) and re-validate (Step 6) after every fix.**
- If vision is unavailable, skip self-check and show the output image directly.

### Step 8: Review loop

After self-check, show the exported image and collect feedback. Apply the **minimal `.d2` edit** for each request, then re-render and re-validate:

| User request | Edit action |
|---|---|
| Change a label | Edit the label after the key: `api: "New label"` |
| Add / remove an element or relation | Add or delete the matching line |
| Change a color | `style.fill` / `style.stroke` on the element, or on a shared `class` |
| Restyle an existing edge | `(a -> b)[0].style.stroke: "#bf4520"` — don't repeat `a -> b` (that adds a 2nd edge) |
| Change layout direction | Swap `direction: right` ↔ `direction: down` |
| Restructure / group | Wrap related elements in a container `group: Label { ... }` (and fix their paths), or regenerate |

- Overwrite the same `diagram.d2` / output file each round — don't create `v1`, `v2`, …
- Run `d2 fmt diagram.d2` on the final source.
- **Safety valve:** after 5 rounds, suggest the user fine-tune the `.d2` directly or at [play.d2lang.com](https://play.d2lang.com).

### Step 9: Report to User
Only after Steps 6–8 pass. Tell the user:
- Path to the `.d2` source file
- Path to the exported SVG/PNG/TXT
- Brief description of what was generated

---

## Import Workflows

Non-default modes — run the same Step 4–9 loop afterwards:

- **Generate a diagram from existing source code** — class diagram of a module, sequence from a request handler, component map of a repo, ER from ORM models / SQL DDL. Read the code, extract the real entities/relationships, draw only what's there.
- **Render D2 embedded in Markdown** — extract ` ```d2 ` blocks (and linked `.d2` files), render each to an image next to the Markdown, and rewrite the Markdown with image links (e.g. to publish to Confluence / Notion, which don't render fenced D2).

---

## Diagram Types

| Type | D2 construct | Use for |
|------|---------|---------|
| Architecture / Component | shapes + containers + `->` | service architecture, module dependencies |
| Sequence | `shape: sequence_diagram` | API calls, protocol flows, message passing |
| Class | `shape: class` | OOP models, data structures |
| ER / Schema | `shape: sql_table` | database schemas |
| Flowchart / Activity | `diamond` / `oval` shapes + labeled edges | workflows, business processes |
| State | rounded shapes + `circle` start/end markers | state machines, lifecycle |
| C4 | `shape: c4-person` + `theme-id: 303` | system context / container maps |
| Grid | `grid-columns` / `grid-rows` | catalogs of unordered peers, dashboards |
| Multi-board | `layers` / `scenarios` / `steps` | drill-downs, variants, animated walkthroughs |

Use the underscore spellings `sequence_diagram`, `sql_table`, `primary_key`, `foreign_key` — they work in every d2 release. Hyphenated variants (`sql-table`, …) are only accepted by newer versions; if `d2render` reports `unknown shape`, switch to the underscore form.

---

## House Style (prevents most compile errors)

1. Plain identifiers (`a-z`, `0-9`, `_`, `-`) as keys, quoted strings as visible labels: `api: "API Gateway"`.
2. Quote any key or label containing `.` `:` `{` `}` `#` `<` `;` `|` — a `.` in a key nests containers (`main.go` creates `main { go }`), `:` starts a label, `#` starts a comment, `{` opens a map.
3. Declare containers before connecting into them, and reference nested shapes by their full path from the root (`services.order -> storage.orderdb`).
4. Titles are text shapes: `title: "My Diagram" {shape: text; near: top-center; style.font-size: 28; style.bold: true}`.
5. Put shared styling into `classes` and apply with `{class: name}` instead of repeating `style.*`.
6. Keep it digestible: ≤ 12–15 shapes per board; push detail into `layers`. Labels short: 1–3 word edge labels.

---

## Syntax Reference

### Architecture / Component Diagram

```d2
title: "Microservices Architecture" {
  shape: text
  near: top-center
  style.font-size: 28
  style.bold: true
}

direction: down

client: Client {shape: person}
gateway: API Gateway {style.fill: "#AED6F1"}

services: Services {
  user: User Service
  order: Order Service
}

userdb: User DB {shape: cylinder}
orderdb: Order DB {shape: cylinder}
kafka: Kafka {shape: queue}

client -> gateway
gateway -> services.user
gateway -> services.order
services.user -> userdb
services.order -> orderdb
services.order -> kafka: events
```

**Shape types** (`key: Label {shape: <type>}`):
- `rectangle` (default) — plain box
- `person` / `c4-person` — user, external actor
- `cylinder` — database
- `queue` — message queue
- `cloud` — external services
- `package`, `page`, `document`, `stored_data`, `step`, `hexagon`, `parallelogram`
- `oval`, `circle`, `diamond` — flowchart terminals and decisions
- `text` — free text (titles, captions)
- `class`, `sql_table`, `sequence_diagram` — special diagram shapes
- containers: any key with a `{ ... }` body of child shapes — `group: Label { a; b }`

**Connections:**
- `a -> b` — arrow
- `a <- b` — reverse arrow
- `a <-> b` — bidirectional (also needed to draw a `source-arrowhead`)
- `a -- b` — line without arrowheads
- `a -> b: label` — labeled edge
- `a -> b -> c` — chain
- `a -> b: {style.stroke-dash: 3}` — dashed (e.g. return / async)
- `a -> b: {style.animated: true}` — animated (SVG)

**Styles** (`style.<key>`): `fill`, `stroke`, `stroke-width`, `stroke-dash`, `border-radius`, `font-color`, `font-size`, `bold`, `italic`, `opacity`, `shadow`, `3d`, `multiple`, `double-border`.

**Light Colors:**

Used for light color mode

- `"#AED6F1"` (blue), `"#A9DFBF"` (green), `"#FAD7A0"` (orange), `"#F1948A"` (red)
- `"#D7BDE2"` (purple), `"#F9E79F"` (yellow), `"#D3D3D3"` (grey)
- or named CSS colors: `lightblue`, `lightgreen`, `lightyellow`, `pink`, `violet`
or other light colors

Used for dark color mode

- `"#1F3A5F"` (blue), `"#1E4D2B"` (green), `"#5C3A0E"` (orange), `"#5E1F1F"` (red), `"#3D2457"` (purple)
- or named CSS colors: `darkblue`, `darkgreen`, `darkorange`, `darkred`, `darkviolet`
or other dark colors — keep `style.font-color` light on dark fills

Always quote hex colors: `style.fill: "#AED6F1"` (an unquoted `#` starts a comment).

---

### Sequence Diagram

```d2
title: "Login Flow" {shape: text; near: top-center; style.font-size: 28; style.bold: true}

shape: sequence_diagram

# Declaration order = left-to-right lifeline order
client: Client
gateway: API Gateway
auth: Auth Service
db: User DB {shape: cylinder}

client -> gateway: POST /login
gateway -> auth.validate: "validateCredentials(user, pass)"
auth.validate -> db: "SELECT * FROM users WHERE email = ?"
db -> auth.validate: user record {style.stroke-dash: 3}
auth.validate -> gateway: 200 OK + JWT token {style.stroke-dash: 3}
gateway -> client: "{ token: \"...\" }" {style.stroke-dash: 3}
```

**Elements:**
- `a -> b: msg` — message; `{style.stroke-dash: 3}` for returns / async replies
- `a -> b.span: msg` — messages to/from `b.span` draw an **activation box** (span) on `b`
- `group_key: Label { a -> b: msg }` — group / fragment (alt, loop, opt…): a container inside the sequence diagram
- `b."note text"` — a note on lifeline `b` (a child shape without connections)
- `a -> b: {style.stroke: red}` — colored message

---

### Class Diagram

```d2
direction: right

User: {
  shape: class
  +id: int
  +name: String
  +email: String
  +login(): bool
  +logout()
}

Order: {
  shape: class
  +id: int
  +createdAt: Date
  +total: float
  +place()
  +cancel()
}

Product: {
  shape: class
  +id: int
  +name: String
  +price: float
}

User -> Order: places {
  source-arrowhead: 1
  target-arrowhead: "*"
}
Order -> Product: contains {
  source-arrowhead: "*"
  target-arrowhead: "*"
}
```

Fields are `name: type`, methods `name(args): returnType`; prefix `+` public, `-` private, `#` protected (quote keys starting with `#`: `"#secret": int`).

**Relationships** (arrowhead shapes: `triangle`, `arrow`, `diamond`, `circle`, `box`, `cf-one`, `cf-one-required`, `cf-many`, `cf-many-required`):
- `A -> B` — association
- `A -> B: {target-arrowhead.shape: triangle; target-arrowhead.style.filled: false}` — inheritance
- same with `style.stroke-dash: 3` — implements interface
- `A -> B: {target-arrowhead.shape: diamond; target-arrowhead.style.filled: true}` — composition
- `A -> B: {target-arrowhead.shape: diamond; target-arrowhead.style.filled: false}` — aggregation
- `A -> B: label {source-arrowhead: 1; target-arrowhead: "*"}` — with multiplicities (labels at the ends)

---

### ER Diagram

```d2
direction: right

user: USER {
  shape: sql_table
  id: int {constraint: primary_key}
  name: varchar
  email: varchar {constraint: unique}
  created_at: datetime
}

ord: ORDER {
  shape: sql_table
  id: int {constraint: primary_key}
  user_id: int {constraint: foreign_key}
  total: decimal
  status: varchar
}

# Column-to-column link; <-> so that BOTH crow's-foot ends are drawn
ord.user_id <-> user.id: places {
  source-arrowhead.shape: cf-many
  target-arrowhead.shape: cf-one-required
}
```

Render ER diagrams with `-l elk` — it routes column-to-column links more cleanly than dagre.

---

### Flowchart / Activity

```d2
direction: down

classes: {
  terminal: {shape: oval}
  decision: {shape: diamond; style.fill: "#F9E79F"}
}

start: Start {class: terminal}
receive: Receive Order
valid: Payment valid? {class: decision}
process: Process Payment
confirm: Send Confirmation Email
ship: Ship Order
failed: Send Payment Failed Email
cancel: Cancel Order
stop: Stop {class: terminal}

start -> receive -> valid
valid -> process: yes
valid -> failed: no
process -> confirm -> ship -> stop
failed -> cancel -> stop
```

---

### State Diagram

```d2
direction: right

classes: {
  initial: {shape: circle; width: 20; label: ""; style.fill: "#333333"}
  final: {shape: circle; width: 20; label: ""; style.fill: "#333333"; style.double-border: true}
}

start: {class: initial}
end: {class: final}

start -> Pending
Pending -> Processing: payment_received
Processing -> Shipped: packed
Shipped -> Delivered: confirmed
Processing -> Cancelled: cancel
Pending -> Cancelled: cancel
Delivered -> end
Cancelled -> end
```

Composite states are containers: `Processing: { Picking -> Packing }`.

---

### C4 Context Diagram

D2 has a built-in C4 theme (`theme-id: 303`) and the `c4-person` shape. There are no C4 macros — model the elements with `classes`:

```d2
vars: {
  d2-config: {
    theme-id: 303 # C4
  }
}

classes: {
  person: {shape: c4-person; style.fill: "#08427B"; style.font-color: "#FFFFFF"}
  system: {style.fill: "#1168BD"; style.font-color: "#FFFFFF"; style.border-radius: 8}
  external: {style.fill: "#999999"; style.font-color: "#FFFFFF"; style.border-radius: 8}
}

customer: "Banking Customer\n[Person]\n\nA customer of the bank" {class: person}
banking: "Internet Banking System\n[Software System]\n\nLets customers view their accounts" {class: system}
mail: "E-mail System\n[Software System]\n\nThe internal Microsoft Exchange system" {class: external}

customer -> banking: "Uses\n[HTTPS]"
banking -> mail: "Sends e-mail via\n[SMTP]"
```

Container level: wrap the containers in a boundary container (`banking: Internet Banking { style.stroke-dash: 4; web: ...; db: ... {shape: cylinder} }`). Prefer plain `\n` labels over markdown (`|md … |`) labels — markdown labels are not rasterized by the PNG fallback.

---

### Grid, Layers and Steps

```d2
# Unordered peers: grid instead of one long strip
services: Microservices {
  grid-columns: 2
  auth: Auth
  billing: Billing
  orders: Orders
  notify: Notifications
}

# Drill-down: click "checkout" in the SVG to open the layer
checkout: Checkout {link: layers.checkout}

layers: {
  checkout: {
    api: Orders API
    queue: Order queue {shape: queue}
    api -> queue
  }
}
```

`d2render` renders the **root board** by default. Pick another board with `-- --target layers.checkout`, or bundle all boards into one animated SVG with `-- --animate-interval 1500` (`steps` = cumulative frames, `scenarios` = independent variants).

---

## Themes

Themes should _not_ be set in the diagram by default. The theme is chosen by the user globally via the `d2render` environment (`D2_COLOR_MODE`, or an explicit `D2_THEME` id — see `d2 themes`). Set `vars.d2-config.theme-id` only when the diagram type needs it (e.g. `303` for C4) or the user asks for a specific theme — `d2render` then keeps the in-file theme.

## Color Scheme

Instead of themes there are two modes supported: `light` and `dark`. These are set by the user with the environment variable `D2_COLOR_MODE`. Default is `light` (theme `Neutral Default`, `0`); `dark` selects `Dark Mauve` (`200`).
When `light` is set use light fill colors, when `dark` is set use dark fill colors with light font colors — when you want to color the diagrams, which is encouraged. See **Light Colors**.
Keep accents purposeful: shared `classes` per role (service, store, external), and at most 1–2 highlighted focal elements.

---

## Converting from PlantUML / Mermaid

Redraw idiomatically — don't transliterate renderer quirks:

| PlantUML | D2 |
|---|---|
| `@startuml` / `@enduml` | not needed |
| `title Foo` | `title: "Foo" {shape: text; near: top-center}` |
| `actor "Name" as id` | `id: Name {shape: person}` |
| `database` / `queue` / `cloud` / `node` / `component` | `shape: cylinder` / `queue` / `cloud` / `rectangle` / `rectangle` |
| `package "X" { }` / `rectangle "X" { }` | container `x: X { ... }` |
| `A --> B : label` | `A -> B: label` |
| `A ..> B` | `A -> B: {style.stroke-dash: 3}` |
| `left to right direction` | `direction: right` |
| `#LightBlue` | `{style.fill: lightblue}` |
| `skinparam` / `!theme` | `classes` / `vars.d2-config.theme-id` |
| sequence `participant` order | declare actors first, in order |
| `activate X` … `deactivate X` | messages to `X.span` |
| `alt` / `loop` … `end` | group container inside the sequence diagram |
| `note over X: text` | `X."text"` |
| `class X { }` / `entity X { }` | `shape: class` / `shape: sql_table` |
| `<\|--` / `*--` / `o--` | `triangle` / filled `diamond` / hollow `diamond` arrowheads |
| `\|\|--o{` | `<->` with `cf-one-required` / `cf-many` arrowheads |
| `[*] --> S` | small `circle` start/end shapes |
| `if (…) then … endif` | `diamond` decision node + `yes` / `no` edges |
| `!include <C4/…>`, `Person()`, `System()`, `Rel()` | `theme-id: 303`, `c4-person`, classes, `->` |
| `@startgantt` / `@startmindmap` | not supported — keep PlantUML |

From Mermaid: `subgraph` → container, `graph LR` → `direction: right`, `sequenceDiagram` → `shape: sequence_diagram`, `erDiagram` → `sql_table`, `classDef` → `classes`.

---

## Common Mistakes

Quick table below; for a per-diagram-type error catalog and the failure-degradation ladder, see [`references/troubleshooting.md`](references/troubleshooting.md).

| Mistake | Fix |
|---------|-----|
| `api.v2 -> db` creates nested containers | Quote the key: `"api.v2" -> db` |
| `nginx:1.25 -> app` | `:` starts a label — `"nginx:1.25" -> app` |
| `a -> b: GET /u/{id}` | `{` opens a map — quote: `a -> b: "GET /u/{id}"` |
| `a: C# service` / `fill: #fff` | `#` starts a comment — quote: `"C# service"`, `"#fff"` |
| `direction: LR` / `subgraph` | Mermaid syntax — `direction: right`, container `{ }` |
| `shape: database` | Not a shape — `shape: cylinder` |
| `fill: red` / `color: white` | Missing `style.` — `style.fill: red`, `style.font-color: white` |
| `unknown shape "sql-table"` | Older d2 — use `sql_table` / `sequence_diagram` |
| Repeating `a -> b` to style it | Creates a 2nd edge — `(a -> b)[0].style.stroke: red` |
| Edge into an undeclared container child | Declare the container first, use the full path `grp.child` |
| Title drawn as a box | `shape: text` + `near: top-center` |
| Source arrowhead / crow's foot missing | Use `<->` instead of `->` |
| Sequence actors out of order | Declare all actors at the top in the desired order |
| Diagram too wide / thin strip | Grid for peers, merge stages, or split into `layers` |
