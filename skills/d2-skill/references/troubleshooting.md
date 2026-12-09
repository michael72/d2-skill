# Troubleshooting & Safe Subset

Deep reference for the Step 6 self-check loop. Read this when `d2render`
exits with an error and fixing the single flagged line did not resolve it.

d2 errors have the form `file:line:col: message` — always start at that line.
`d2 validate` (and `d2render -c`) does **not** catch everything: unknown shape
names, for example, only fail at render time. Always do a real render.

## Failure-degradation ladder

If re-rendering after a targeted line fix still fails (or the layout is
unusable), simplify in this order, re-running Step 5 after each step. Stop as
soon as it renders:

1. **Remove exotic shapes** — drop `shape:` and fall back to plain rectangles.
2. **Strip styling** — delete `classes`, `style.*`, globs (`*`, `**`) and
   `vars.d2-config`; render plain first.
3. **Remove markdown, notes and icons** — `|md … |` blocks, `icon:` URLs and
   sequence notes are common parse / render traps.
4. **Simplify labels** — drop special characters; wrap any remaining label in `"…"`.
5. **Reduce edges** — cut redundant relationships; a smaller graph lays out more reliably.
6. **Switch diagram type** — if a feature simply isn't supported, render the
   core idea in a simpler construct rather than forcing the current one.

Re-add the dropped styling only once the structure renders cleanly.

## Common errors by category

### General (any diagram)
- `connection missing destination` — dangling `a ->`; finish or remove the edge.
- `maps must be terminated with }` / `edge map keys must be reserved keywords` /
  `missing value after colon` — an unquoted `{`, `:` or `#` in a key or label
  (e.g. `GET /u/{id}`, `style.fill: #fff`). Quote it.
- Unexpected nesting without an error — an unquoted `.` in a key. Quote it.
- `unknown shape "…"` — typo or a spelling your d2 version doesn't know
  (`sql-table` → `sql_table`, `database` → `cylinder`).
- `invalid style keyword: "…"` — style keys live under `style.` and use kebab-case
  (`style.font-color`, `style.stroke-dash`, `style.border-radius`).
- Smart quotes / non-breaking spaces pasted from a doc or chat — retype the line.
- Unbalanced `{ }` or an unterminated `|md` block.
- Hex colors must be quoted: `style.fill: "#AED6F1"`.

### Containers & references
- `a.b -> c` where `a` is meant as a single node: the dot created a container. Quote `"a.b"`.
- Edges to children must use the full path from the current scope
  (`services.user`); inside a container `_` refers to its parent.
- Edges from a container to its own descendant are not supported by `dagre` —
  use `-l elk` or connect a child instead.
- One shape cannot belong to two containers; use a shared external node.
- Connections cannot attach to another connection — insert a small junction node.

### Sequence
- Lifelines render in **declaration order** — declare every actor at the top,
  including actors only used inside groups.
- Spans (activation boxes) are children of the actor: `a -> b.span: call`.
- A group is any container inside the sequence diagram; its edges must use
  actors already declared at the top.
- Use `shape: sequence_diagram` (underscore) on older d2 versions.

### Class
- Methods need parentheses in the key: `+login(): bool`; a field with `()`
  becomes a method.
- Keys starting with `#` (protected) must be quoted: `"#secret": int`.
- Multiplicities go in `source-arrowhead` / `target-arrowhead` labels; quote `"*"`.

### ER / sql_table
- Constraints: `{constraint: primary_key}`, `foreign_key`, `unique`, or a list
  `{constraint: [primary_key; unique]}`.
- Column-to-column edges reference `table.column`; quote columns with dots.
- `source-arrowhead` only renders with `<->` — use it for crow's foot on both ends.
- `elk` routes column links much more cleanly than `dagre`.

### Flowchart / State
- Labels with `?` are fine; labels with `:` must be quoted.
- Start / end markers are just small `circle` shapes with `label: ""`.
- Composite states are containers: `Processing: { Picking -> Packing }`.

### Multi-board (layers / scenarios / steps)
- Without `--target ''`, d2 writes a **directory** (`out/index.svg`, `out/<board>.svg`)
  instead of a file. `d2render` handles this by rendering the root board only.
- `link: layers.x` must point to an existing board name.

### PNG export
- `D2 needs to install Chromium … failed to read user input: EOF` — d2's PNG
  exporter needs a headless browser. `d2render` falls back to `rsvg-convert` /
  ImageMagick automatically; install `librsvg2-bin` (Debian/Ubuntu),
  `librsvg` (Homebrew) or ImageMagick if none is present.
- Missing text in rasterized PNGs: markdown / LaTeX labels are SVG
  `foreignObject`s, which `rsvg-convert` doesn't draw. Use plain `\n` labels or
  deliver SVG.

### Theme
- A theme set in the file (`vars.d2-config.theme-id`) is overridden by a CLI
  `--theme`. `d2render` only adds `--theme` when the file sets none.
- Text-shape titles can vanish on some themes (e.g. C4, white text on white) —
  set `style.font-color` explicitly.
