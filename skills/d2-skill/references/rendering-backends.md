# Rendering Backends — Selection, Precedence & Transparency

The skill renders locally only, through the `d2` CLI, wrapped by the bundled
`scripts/d2render`. Nothing is sent to a remote service (no `d2 play`, no
play.d2lang.com upload) unless the user explicitly asks for it.

Use a local output directory for rendering: next to the Markdown the diagram
belongs to, or `./.tmpd2/` for scratch previews.

## d2render

```sh
Usage: d2render [-f input.d2] [-o output.<type>] [-t <type>] [-l <layout>] [-- <extra d2 args>]

Renders D2 source through the local `d2` CLI.

  -f <file>    read D2 source from <file> (default: STDIN)
  -o <file>    write result to <file>; its extension selects the output
               type (default: STDOUT)
  -t <type>    output type: one of svg, png or txt; takes precedence over the
               extension of -o (default: txt)
  -l <layout>  layout engine: dagre, elk or tala (default: $D2_LAYOUT or dagre)
  -c           check only: validate the source, render nothing
  -h           show this help

  Everything after `--` is passed to `d2` unchanged (e.g. -- --sketch --pad 20).

Environment:
  D2_COLOR_MODE  light (default) or dark - selects the default theme
  D2_THEME       explicit theme id (see `d2 themes`); overrides D2_COLOR_MODE
  D2_LAYOUT      default layout engine
  D2_PAD         padding in pixels (d2 default: 100)

Examples:
  d2render -f diagram.d2 -o diagram.svg
  cat diagram.d2 | d2render -t png > diagram.png
  echo 'a -> b: hello' | d2render
  d2render -c -f diagram.d2

  this one will give an error output (exit code 1):
  echo 'a -> ' | d2render
    -> err: ... 1:1: connection missing destination
```

## What d2render does

1. **Validate** — `d2 validate`; syntax errors are reported as `line:col: message`.
2. **Theme** — adds `--theme 0` (`light`) or `--theme 200` (`dark`) from
   `D2_COLOR_MODE`, unless `D2_THEME` is set or the source itself sets
   `theme-id` / `dark-theme-id` (CLI flags would otherwise override the file).
3. **Board selection** — renders only the root board (`--target ''`), so a
   source with `layers` / `scenarios` / `steps` still yields one file. Pass
   `-- --target layers.x` for another board or `-- --animate-interval 1500`
   to bundle all boards into one animated SVG.
4. **Render** — `d2 … input.d2 output.<type>` with stdin closed, so d2 never
   blocks on its interactive "install Chromium?" prompt.
5. **PNG fallback** — if d2's own PNG export fails (it needs a headless
   Chromium), render SVG and rasterize it with `rsvg-convert -z 2`
   (preferred), `magick` or `convert`.
6. **Check bytes** — non-empty; SVG starts with `<?xml` / `<svg`; PNG has the
   PNG signature. Exit code 1 otherwise.

## Output types

| Type | Use for | Notes |
|---|---|---|
| `svg` | default deliverable, docs, web | crisp, interactive (`link`, `tooltip`), supports animation |
| `png` | chat, slides, vision self-check | via d2 or the rasterizer fallback; markdown / LaTeX labels need d2's native PNG |
| `txt` | quick syntax / structure check | ASCII art; SQL tables and classes render poorly |

Other d2 formats (`pdf`, `pptx`, `gif`) need d2's Chromium-based exporter —
call `d2` directly for them when the user asks.

## Layout engines

| Engine | When |
|---|---|
| `dagre` | default; simple flat or lightly nested graphs, flowcharts, state machines |
| `elk` | many containers, dense graphs, `sql_table` column-to-column links, strict orthogonal routing |
| `tala` | only if `d2 layout` lists it (separate install / license in older versions); best for container-heavy architecture and per-container `direction` |

`d2 layout <engine>` lists engine-specific options (spacing, node padding …),
which can be passed after `--`.
