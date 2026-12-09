# d2-skill — From Text to Clean D2 Diagrams

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
[![Agent Skills](https://img.shields.io/badge/Agent%20Skills-compatible-2ea44f)](https://agentskills.io)

This skill is based on [michael72/plantuml-skill](https://github.com/michael72/plantuml-skill) (itself based on [Agents365-ai/plantuml-skill](https://github.com/Agents365-ai/plantuml-skill)) and borrows ideas from the official [d2lang D2 skill](https://github.com/d2lang/d2/blob/master/skills/d2/SKILL.md).

A skill that turns natural-language descriptions into `.d2` [D2](https://d2lang.com) source and exports diagrams to SVG / PNG / TXT via `d2render`, a small bundled wrapper around the local `d2` CLI.

Works with **Claude Code, Cursor, Copilot, OpenClaw, Codex, Hermes**, and any agent compatible with the [Agent Skills](https://agentskills.io) format.

<p align="center">
  <img src="assets/example.png" width="700" alt="Microservices architecture rendered from a natural-language prompt via D2">
</p>

## ✨ Highlights

- **9 diagram constructs** — architecture, sequence, class, ER (`sql_table`), flowchart, state, C4, grids, multi-board (`layers` / `steps`) — each with a tested syntax template
- **`d2render` wrapper** — same interface as `pumlcli` (`-f`, `-o`, `-t`, STDIN/STDOUT), validates the source, checks the produced bytes, and returns clean `line:col` errors
- **PNG without Chromium** — falls back to `rsvg-convert` / ImageMagick when d2's own PNG exporter isn't available
- **Theming owned by you** — the skill writes no theme; `D2_COLOR_MODE` (`light` / `dark`) or `D2_THEME` picks it, in-file themes (e.g. C4) are respected
- **Dependency-aware layout pass** — orders declarations by dependencies and chains, picks `direction`, groups with containers, declares sequence actors in order, chooses `dagre` vs `elk`
- **Common Mistakes guide** — quoting rules (`.`, `:`, `{`, `#`), version-dependent spellings, edge restyling, arrowhead pitfalls
- **Vision self-check + review loop** — reads the rendered PNG to catch readability defects (boxed titles, missing arrowheads, thin strips, label overlap), auto-fixes (≤2 rounds), then iterates with you (≤5 rounds)
- **Beyond text → diagram** — generates diagrams from **source code**, renders D2 **embedded in Markdown**, and **converts PlantUML / Mermaid** to idiomatic D2

## 🖼️ Examples

> [!TIP]
> **The hero image above was generated from this single prompt:**

```
Create a microservices e-commerce architecture with Mobile/Web/Admin clients,
API Gateway, User/Order/Product/Payment services, Kafka event bus,
Notification service, and User DB / Order DB / Product DB / Redis Cache /
Stripe API
```

Source `.d2` and rendered PNG live in [`assets/`](assets/).

### More examples — different diagram types

The PlantUML examples of the plantuml-skill, converted to D2. Sources + PNGs in [`assets/examples/`](assets/examples/); re-render them with [`assets/render-examples.sh`](assets/render-examples.sh).

<table>
  <tr>
    <td align="center"><img src="assets/examples/sequence-oauth.png" width="240" alt="OAuth 2.0 authorization code flow sequence diagram"><br><sub><b>Sequence</b></sub></td>
    <td align="center"><img src="assets/examples/class-blog.png" width="240" alt="Blog domain class diagram"><br><sub><b>Class</b></sub></td>
    <td align="center"><img src="assets/examples/er-ecommerce.png" width="240" alt="E-commerce database ER diagram"><br><sub><b>ER</b></sub></td>
  </tr>
  <tr>
    <td align="center"><img src="assets/examples/state-order.png" width="240" alt="Order lifecycle state machine"><br><sub><b>State</b></sub></td>
    <td align="center"><img src="assets/examples/activity-cicd.png" width="240" alt="CI/CD pipeline flowchart"><br><sub><b>Flowchart</b></sub></td>
    <td align="center"><img src="assets/examples/c4-banking.png" width="240" alt="Internet banking C4 system context diagram"><br><sub><b>C4 Context</b></sub></td>
  </tr>
</table>

## 🚀 Installation

### 1. Install the tools

```bash
# d2 (Linux / macOS)
curl -fsSL https://d2lang.com/install.sh | sh -s --
# or: brew install d2  |  go install oss.terrastruct.com/d2@latest
```

Optional, for PNG export without Chromium: `rsvg-convert` (`apt install librsvg2-bin` / `brew install librsvg`) or ImageMagick.

Optionally set `D2_COLOR_MODE=light` or `dark` (or an explicit `D2_THEME` id from `d2 themes`) to choose the colors.

### 2. Install the skill

```bash
git clone https://github.com/michael72/d2-skill.git /tmp/d2-skill
cp -r /tmp/d2-skill/skills/d2-skill ~/.claude/skills/d2-skill
```

Common paths: `~/.claude/skills/` (Claude Code), `~/.config/opencode/skills/` (Opencode), `~/.openclaw/skills/` (OpenClaw), `~/.agents/skills/` (Codex).

Optionally put the renderer on your `PATH`:

```bash
ln -s ~/.claude/skills/d2-skill/scripts/d2render ~/.local/bin/d2render
```

## ⚡ Quick Start

After installation, just describe what you want:

```
Create a sequence diagram showing the OAuth 2.0 authorization code flow with
Client, Authorization Server, Resource Server, and User. Include the redirect,
token exchange, and resource access steps with activation boxes.
```

The skill picks the right diagram type, generates the `.d2` source, and exports to SVG/PNG/TXT.

Or use the renderer directly:

```bash
echo 'client -> api: HTTPS' | skills/d2-skill/scripts/d2render
```

```bash
skills/d2-skill/scripts/d2render -f diagram.d2 -o diagram.svg
```

## 🧩 Supported Diagram Types

| Category | Examples | Notable features |
| --- | --- | --- |
| Architecture / Component | services, modules, queues, databases, clouds | containers, `person` / `cylinder` / `queue` / `cloud` shapes, `classes` |
| Sequence | API calls, OAuth flows, protocol traces | declaration-ordered lifelines, spans (activation boxes), groups, notes |
| Class | OOP models, data structures | `shape: class`, visibility, multiplicities, UML arrowheads |
| ER / Schema | database schemas | `shape: sql_table`, PK/FK/UNQ constraints, column-to-column crow's-foot links |
| Flowchart / Activity | workflows, pipelines | `diamond` decisions, `oval` terminals, labeled branches |
| State | state machines, lifecycles | start/end markers, composite states as containers |
| C4 | system context / container maps | built-in C4 theme, `c4-person` |
| Grid / Multi-board | catalogs, drill-downs, walkthroughs | `grid-columns`, `layers`, `steps`, animated SVG |

## 🔄 How it works

**check `d2render` works** → **pick diagram type** → **generate `.d2` source** → **lay it out** (order by dependencies and chains, pick `direction`, group in containers, declare sequence actors in order, choose `dagre`/`elk`) → **render with `d2render`** (SVG by default, or PNG/TXT) → **validate & self-correct (fix syntax, ≤3 rounds)** → **vision self-check readability and auto-fix (≤2 rounds)** → **review loop on your feedback (≤5 rounds)** → **save output + report paths**. Rendering is fully local.

## 🆚 Comparison

### vs Native Agent (no skill)

| Feature | Native agent | d2-skill |
| --- | --- | --- |
| Generate D2 source | ✅ (often with Mermaid-isms) | ✅ house style + pitfalls table |
| Export to SVG/PNG/TXT | ❌ outputs text only | ✅ one `d2render` call |
| PNG without a browser download | ❌ | ✅ `rsvg-convert` / ImageMagick fallback |
| Self-correct on render error | ❌ ships broken output | ✅ checks exit code / bytes, fixes syntax, retries (≤3 rounds) |
| Vision self-check + review loop | ❌ never looks at the render | ✅ reads the PNG, auto-fixes readability (≤2), then iterates (≤5) |
| Dependency-aware layout | ❌ declaration order only | ✅ reorders by dependencies/chains, picks direction and engine |
| Theming | ad-hoc per diagram | ✅ `D2_COLOR_MODE` / `D2_THEME`, in-file themes respected |
| PlantUML / Mermaid conversion | ❌ literal transliteration | ✅ mapping table, idiomatic redraw |
| Offline / air-gapped | — | ✅ every render is local |

### vs plantuml-skill

| | plantuml-skill | d2-skill |
| --- | --- | --- |
| Renderer | `pumlcli` → local `pumlsrv` (Java) | `d2render` → local `d2` (single Go binary) |
| Strength | strict UML notation, gantt, mind maps, C4 macros | modern look, containers, SQL tables, layers, animation |
| Not supported | — | gantt, mind maps, use-case / timing diagrams |

## 🎯 When to use (and when not to)

**Good fit:**

- Architecture and system diagrams with nested containers
- Sequence, class, ER/SQL, state and flowchart diagrams with a clean modern look
- Diagrams-as-code in CI pipelines and docs-as-code repos
- Step-by-step / drill-down diagrams (`layers`, `steps`, animated SVG)

**Reach for a sibling skill instead when you need:**

- **Strict UML, gantt, mind maps** → [plantuml-skill](https://github.com/michael72/plantuml-skill)
- **Diagrams rendered inline in GitHub Markdown** → [mermaid-skill](https://github.com/Agents365-ai/mermaid-skill)
- **Freeform, pixel-exact diagrams** → [drawio-skill](https://github.com/Agents365-ai/drawio-skill)
- **A hand-drawn look** → `d2render … -- --sketch`, or [excalidraw-skill](https://github.com/Agents365-ai/excalidraw-skill)

## 👤 Author

**michael72**

- GitHub: <https://github.com/michael72>

## 📄 License

[MIT](LICENSE)
