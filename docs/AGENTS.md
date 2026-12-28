# docs/ — Project Documentation

This file governs all user-facing documentation. The documentation framework is **MkDocs Material** — do not substitute
another framework unless the user explicitly requests it.

MkDocs site for PoE2 Currency Exchange Optimizer. Built with **mkdocs-material** in **offline mode** — the generated site is
self-contained and viewable by opening HTML files directly in a browser without a web server. Configured by
`mkdocs.yml` at the repository root and built to `site/` via `mkdocs build` (run from the repository root).

## Directory Layout

Keep this tree up to date: when adding, removing, or renaming a page, update it.

```
poe2-currency-exchange-optimizer/
├── mkdocs.yml                         ← Site config: theme, nav order, extensions, plugins, exclude_docs
└── docs/                              ← docs_dir: Markdown source pages (one file per nav entry)
    ├── assets/
    │   └── diagrams/                  ← Generated diagram PNGs (committed to repo)
    │       └── rate-flow.gv.png
    ├── index.md                       ← Landing page, table of contents, quick start
    ├── installation.md
    ├── usage.md
    ├── routes.md
    ├── content.md
    ├── configuration.md
    ├── development.md
    ├── diagrams/                      ← Graphviz Python scripts (one per diagram), not published
    │   ├── generate_all.py            ← Runner: regenerates all diagrams at once
    │   └── rate_flow.py               ← Sources to recommendation (routes.md)
    └── AGENTS.md                      ← THIS FILE, not published
```

> **Directive:** This directory structure is mandatory. Keep `mkdocs.yml` at the repository root, Markdown pages in
> `docs/`, and diagram scripts in `docs/diagrams/`. Everything in `docs/` is published unless `mkdocs.yml`'s
> `exclude_docs` lists it: keep `/AGENTS.md` and `/diagrams/` there, anchored with a leading `/` (an unanchored
> `diagrams/` also matches `assets/diagrams/` and drops the generated images), and add any other file that is not a
> page or an asset.

## Page Descriptions

Update this table when pages are added, removed, or significantly changed.

| File | Lines | What It Covers |
|---|---:|---|
| `index.md` | 45 | What the tool does, the three rate sources, quick start, contents, credits and license |
| `installation.md` | 46 | Requirements, folder layout, first start, upgrading from PoE2-Rates |
| `usage.md` | 82 | Reading rates, the main window, Edit Rates and Create Rate, calibration, working without the reader |
| `routes.md` | 61 | The rate flow diagram, the route table, the Vaal example, the rate that counts, recommendations |
| `content.md` | 50 | Item list and icons: sources, when they are built, safety, the `items.jsonl` format |
| `configuration.md` | 44 | Settings in the script, options in the `.ini`, the files the tool writes |
| `development.md` | 49 | Unit tests, load check, CI, building this site |

## Navigation Order

Defined in `mkdocs.yml` under `nav:`. The order is intentional — it follows a user's path: install, use, understand
the numbers, then reference material, with development last:

1. **Home** → `index.md`
2. **Installation** → `installation.md`
3. **Usage** → `usage.md`
4. **Routes and rates** → `routes.md`
5. **Item list and icons** → `content.md`
6. **Settings and saved data** → `configuration.md`
7. **Development** → `development.md`

## Diagrams

All diagrams are authored as Python scripts using the `graphviz` package. Do not use other diagramming tools
(PlantUML, Mermaid, draw.io, etc.) unless the user explicitly requests it.

Diagram scripts live in `docs/diagrams/`. Each diagram has its own separate Python script file. A
`generate_all.py` runner script discovers and executes all sibling `*.py` scripts to regenerate every diagram at once.

### Requirements

- **Python `graphviz` package** — pinned in the `docs` dependency group of `pyproject.toml`.
- **Graphviz system package** — the `dot` binary must be installed (e.g. `apt install graphviz`,
  `brew install graphviz`). The Python package is a binding, not a standalone renderer.

### Conventions

- **One script per diagram.** Each diagram must be in its own `*.py` file under `docs/diagrams/`. Do not combine
  multiple diagrams into a single script.
- Each script must be self-contained: define the graph, render to
  `docs/assets/diagrams/<diagram-name>.gv.png`, and be independently runnable from the repo root via
  `python docs/diagrams/<script_name>.py`.
- **`generate_all.py`** is the runner script. It auto-discovers all sibling `*.py` files (excluding itself) and
  executes each one. Always use this script to regenerate all diagrams:

  ```bash
  python docs/diagrams/generate_all.py    # run from repo root
  ```

- Output PNGs are committed to the repo and referenced by documentation pages via relative Markdown image links
  (e.g. `![Data Flow](assets/diagrams/data-flow.gv.png)`).
- Use `format='png'` and a consistent DPI/style across all scripts (match `rate_flow.py`: left to right, 150 DPI,
  Helvetica, rounded boxes in indigo, outcomes in amber).
- The diagram scripts are Python code: `ruff`, `deadcode`, `pyrefly` and `pylint` apply (see `lint/AGENTS.md`).
- **Do not hand-edit generated PNGs** — always regenerate from the script.
- **Do not put diagram logic inside `generate_all.py`** — it is strictly a runner.

### Adding a New Diagram

1. Create a new file `docs/diagrams/<new_diagram>.py`.
2. Use the `graphviz` Python package (`graphviz.Digraph` or `graphviz.Graph`).
3. Render output to `docs/assets/diagrams/<new-diagram>.gv.png`: hyphens in the image name, underscores in the
   script name (ruff's naming rules).
4. Reference the PNG from the relevant documentation page.
5. Run `python docs/diagrams/generate_all.py` to verify all diagrams build successfully.
6. Update the directory layout tree in this file.

## Build

The site is built for **offline use only** — no development server is needed or intended.

### Requirements

- **`mkdocs`** and **`mkdocs-material`** are mandatory dependencies, pinned in the `docs` dependency group of
  `pyproject.toml`.
- Do not substitute `mkdocs-material` with another MkDocs theme or documentation framework.

Before running any Python command below, ensure the virtual environment is activated. See the **Virtual Environment**
section in the root `AGENTS.md` for the scan-and-activate procedure.

```bash
# Install docs dependencies (pip 25.1 or later, for --group)
pip install --group docs

# Regenerate the diagrams, then build static site to site/ (run from the repository root)
python docs/diagrams/generate_all.py
mkdocs build --strict
```

`--strict` turns warnings (a broken link, a page missing from `nav`) into errors; CI builds the same way.

### Publishing

`.github/workflows/docs.yml` builds the site the same way on every push to `main` and publishes it on GitHub Pages
(`site_url` in `mkdocs.yml`: `https://gabortega.github.io/poe2-currency-exchange-optimizer/`). The published copy is
the offline build served as it is; nothing about the build changes for it. It needs, once, in the repository's
settings: **Pages > Build and deployment > Source: GitHub Actions**. `tests.yml` builds the site as a check on every
push and pull request; only `docs.yml` publishes.

After building, open `site/index.html` directly in a browser to view the documentation. All assets,
search functionality, and navigation work without a server.

### `mkdocs.yml` Configuration Notes

The following settings in `mkdocs.yml` are required and must not be changed:

- **`use_directory_urls: false`** — generates `page-name.html` instead of `page-name/index.html`, enabling direct
  file:// browsing without a server.
- **`exclude_docs: [/AGENTS.md, /diagrams/]`** — keeps this file and the diagram scripts, which live in `docs/`, off the
  published site.
- **`plugins: [search, offline]`** — the `offline` plugin bundles the search index and all assets into the static
  output so nothing requires network access.
- **Light/dark mode toggle** — the `theme.palette` must define two schemes with toggle switches:

  ```yaml
  theme:
    palette:
      - scheme: default
        toggle:
          icon: material/brightness-7
          name: Switch to dark mode
      - scheme: slate
        toggle:
          icon: material/brightness-4
          name: Switch to light mode
  ```

  Do not remove the palette toggle or reduce it to a single scheme. Both light (`default`) and dark (`slate`) modes
  must be available to the reader.

Do not add `mkdocs serve` usage to documentation or workflows. Do not change `use_directory_urls`
> to `true`. Do not remove the `offline` plugin or the light/dark mode toggle. The site is designed to be built once
> and opened as local HTML files.

## Guidelines for Agents

### Structure & Navigation

- **Do not reorder the `nav` list in `mkdocs.yml`** without explicit direction — the sequence is deliberate.
- **Keep each page self-contained.** Pages should be readable independently; use cross-links rather than assuming the
  reader has read prior pages.
- **When adding a new page:** add it to `mkdocs.yml` `nav`, add a row to the table of contents in `index.md`, and
  add an entry to the Page Descriptions table above.
- **When renaming or moving a page:** update `mkdocs.yml` `nav`, `index.md` table of contents, all cross-links in
  other pages, and the layout and table in this file.
- **Do not restructure, reorder, or reorganise existing pages** unless the user explicitly requests it. Keep edits
  scoped to the content that needs to change.

### Language & Tone

The documentation is written for Path of Exile 2 players on Windows who want to trade on the Currency Exchange with
the tool, and, on the Development page, for contributors. Explanations are thorough but not condescending.
Technical terms are defined on first use.

All documentation must use **formal, impersonal language**.

#### General Writing Principles

- **Use present tense.** Describe what the software does, not what it will do.
- **Use active voice where possible.** Passive voice is acceptable when there is no clear agent.
- **One idea per sentence.** Keep sentences short and declarative.
- **Use the definite article ("the") rather than demonstratives ("this", "that") when referring to components.**
- **Avoid filler words and empty phrases.** Cut words that add no meaning.
- **Introduce acronyms and abbreviations on first use.**
- **Be precise about quantities and conditions.** Avoid "some", "various", "several" when a specific number or list can
  be given.
- **Link rather than repeat.** When a concept is explained on another page, link to it.
- **Use consistent terminology.** Refer to the same concept with the same term throughout.
- **Put conditional clauses before instructions** so the reader knows whether the instruction applies before reading it.

#### Prohibited Patterns

The following rules apply without exception:

- **No second-person pronouns.** Do not use `you`, `your`, `you're`, `you'll`, or `yours`.
- **No first-person pronouns.** Do not use `we`, `our`, `us`, or `ourselves`.
- **No contractions.** Always use the full form (`do not`, `cannot`, `will not`, etc.).
- **No casual phrasing.** Avoid conversational openers and hedging language.
- **No informal vocabulary.** Avoid vague or colloquial words.

#### Permitted Exceptions

- **Imperative mood in procedures and fix instructions:** Permitted and preferred.
- **"just" meaning "only":** Standard formal English, permitted.

### Formatting

- **Admonitions** use the `admonition` extension (`!!! note "Title"`, `!!! warning "Title"`), not Markdown
  blockquotes. Keep this consistent.
- **Code examples** use fenced code blocks with language tags. Always include the language tag.
- **Tables** use standard Markdown pipe tables. Align columns for readability in source.
- **Preserve all code snippets, examples, and tables verbatim** unless the change specifically requires updating them.
- **Do not add MkDocs plugins or extensions** without explicit direction — the current set (`search`, `offline`,
  `tables`, `fenced_code`, `codehilite`, `admonition`, `toc`) is intentionally minimal.

### Keeping Documentation in Sync

- **When a source code change affects user-facing behaviour** (new config fields, changed defaults, new CLI flags,
  modified API signatures, new error messages, changed output schema, etc.), the corresponding page(s) **must be
  updated in the same change**.
- **When updating a docstring** for a public function that is also documented in these pages, ensure the documentation
  page reflects the same description.
