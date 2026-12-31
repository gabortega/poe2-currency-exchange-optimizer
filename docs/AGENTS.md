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
    │   ├── diagrams/                  ← Generated diagram PNGs (committed to repo)
    │   │   ├── fuzzy-matching.gv.png
    │   │   ├── glyph-reading.gv.png
    │   │   ├── icon-matching.gv.png
    │   │   ├── name-drawing.gv.png
    │   │   ├── name-reading.gv.png
    │   │   ├── rate-flow.gv.png
    │   │   └── screen-reading-flow.gv.png
    │   ├── reader/                    ← The reader's steps on a saved picture of each layout (screen-reader.md), drawn
    │   │                                 from the values its own functions give: reading-numbers-{controller,keyboard}.png
    │   │                                 (GrayPixels, FindShapes, ShrinkShape, MatchDigit, MatchPair; divine-for-exalted),
    │   │                                 reading-letters-{controller,keyboard}.png are historical examples of the old
    │   │                                 reader, no longer used on the page; method-*.png and method-values.json, the
    │   │                                 pictures and values of the three method diagrams (reader_panels.ahk; the JSON
    │   │                                 is in exclude_docs)
    │   └── screenshots/               ← Taken by hand: app windows main-window, edit-rates (README.md, usage.md),
    │                                     create-rate, new-item (usage.md); the in-game exchange, cropped to its window
    │                                     (usage.md, the same pair in both): currency-exchange.jpg, controller layout;
    │                                     currency-exchange-keyboard.jpg, keyboard-and-mouse layout (from the Steam
    │                                     capture of tests/fixtures/exchange/keyboard/divine-for-exalted.png)
    ├── index.md                       ← Landing page, table of contents, quick start
    ├── installation.md
    ├── usage.md
    ├── routes.md
    ├── content.md
    ├── configuration.md
    ├── development.md
    ├── screen-reader.md
    ├── diagrams/                      ← Graphviz Python scripts (one per diagram), not published
    │   ├── generate_all.py            ← Runner: regenerates all diagrams at once
    │   ├── fuzzy_matching.py          ← Letters read to an item, or a question: FuzzyMatcher (screen-reader.md)
    │   ├── glyph_reading.py           ← The glyph method on one saved name: band, cut-offs, characters (screen-reader.md)
    │   ├── icon_matching.py           ← The item picture to a group: grid, closest icons, badge (screen-reader.md)
    │   ├── name_drawing.py            ← The drawings pick in the group: scores, lead, stray ink (screen-reader.md)
    │   ├── name_reading.py            ← One item name: ReadName, NameByDrawing, NameFromLetters (screen-reader.md)
    │   ├── rate_flow.py               ← Sources to the route table and details (routes.md)
    │   ├── reader_panels.ahk          ← Windows: the three method diagrams' pictures and values, by the reader's code
    │   └── screen_reading_flow.py     ← One press of F6: DoRead, ReadKeyboardLayout (screen-reader.md)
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
| `index.md` | 81 | What the tool does and why routes beat direct trades, key terms, the three rate sources, the two versions, quick start, contents (with the note that the last two pages are for developers), credits and license |
| `installation.md` | 93 | Requirements (what AutoHotkey is, the DLLs: `Match.dll` required, `Pixels.dll`, `Names.dll` and `Numbers.dll` for screen reading, why Windowed Fullscreen), compiled version, folder layout, first start |
| `usage.md` | 244 | Reading rates, the in-game Currency Exchange and its order book (both layouts, a screenshot each, described alike), the main window and averaging, Edit Rates, Create Rate, New item, calibration, working without the reader |
| `routes.md` | 89 | The rate flow diagram, how a route is worked out, the route table (rounding, gold, liquidity), the Vaal example, the rate that counts, choosing a route (what the details flag) |
| `content.md` | 80 | Item list and icons: sources (PoE2DB, RePoE), when they are built, the item names drawn for the screen reader (`Build-KeyNames`, the Fontin download), safety, the `Items.jsonl` format (JSON Lines) |
| `configuration.md` | 77 | The `[Settings]` section of the `.ini` (every setting, defaults, bad values), the rest of the file, the files the tool writes (CSV history) |
| `development.md` | 194 | Unit tests (Routing, Core, ScreenReader), exit codes, UI tests (locally and on `main`), coverage (function level, the badge), load check, CI and linters, the compiled version and tags, building this site |
| `screen-reader.md` | 406 | How F6 reads the exchange (`src/Lib/Screen/`), with two figures of the number steps (one per layout, `assets/reader/`) and six diagrams (one press, one name, fuzzy matching, and the three methods on one saved name: glyphs, item picture, drawings): why not OCR, the steps from key press to rates, numbers, names (name picture, item picture, letters), fuzzy matching (edit distance, similarity, the two passes, unclear, its speed), whole names drawn as each layout shows them (Fontin Regular, Fontin SmallCaps) and the New item window, the checks on a reading, layout-neutral; then one section per layout, alike (the controller layout, the keyboard-and-mouse layout), gold costs (from PoE2DB, never read), how it is tested, limits |

## Navigation Order

Defined in `mkdocs.yml` under `nav:`. The order is intentional — it follows a user's path: install, use, understand
the numbers, then reference material, with the pages for developers last:

1. **Home** → `index.md`
2. **Installation** → `installation.md`
3. **Usage** → `usage.md`
4. **Routes and rates** → `routes.md`
5. **Item list and icons** → `content.md`
6. **Settings and saved data** → `configuration.md`
7. **Development** → `development.md`
8. **Screen reading** → `screen-reader.md`

The last two are for developers and the curious, not for everyday use; `index.md` says so in a note under its contents
table. Keep technical detail there rather than in the user pages.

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
  Helvetica, rounded boxes in indigo, outcomes in amber). The three method diagrams (`glyph_reading.py`,
  `icon_matching.py`, `name_drawing.py`) run top to bottom instead: their pictures are wide.
- **Pictures from the reader's code.** A diagram that shows the reader's steps takes its pictures and numbers from a
  run of the reader itself, never from a hand-made image or a typed value: `reader_panels.ahk` (Windows, with the
  DLLs, the item list and icons, as the screen tests) writes `assets/reader/method-*.png` and `method-values.json`,
  which the three method diagrams read. Run it again, then `generate_all.py`, whenever the reader, its constants or
  its example picture change. It isn't a `.py`, so `generate_all.py` doesn't run it, and CI's Linux docs job doesn't
  need Windows.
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

`.github/workflows/docs.yml` builds the site the same way on every push and pull request, and on `main` publishes it on GitHub Pages
(`site_url` in `mkdocs.yml`: `https://gabortega.github.io/poe2-currency-exchange-optimizer/`). The published copy is
the offline build served as it is; nothing about the build changes for it. It needs, once, in the repository's
settings: **Pages > Build and deployment > Source: GitHub Actions**. It runs beside the app's
pipeline (`ci.yml`), not in it: a docs failure shows on the push or pull request, but never holds up the tests or the
`.exe`.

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
the tool, and, on the Development page, for contributors. The reader is assumed to be at a **junior level in computer
science and in finance**: comfortable with files, a terminal and percentages, but not necessarily with order books,
arbitrage, liquidity, APIs, unit tests or CI. Explanations are thorough but not condescending.

The site uses **informal but impersonal language**: plain words, short sentences, contractions allowed, a worked
example or a "why?" where it helps, and every concept explained in a sentence or two where it first matters (finance
terms such as spread, arbitrage, liquidity, transaction cost; computing terms such as API, hotkey, JSON, CSV, exit code,
CI). It never addresses the reader as "you" (a user decision, also applied to `CONTRIBUTING.md`, which in addition
avoids contractions). The `AGENTS.md` files keep their terse working register.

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
- **No slang or memes**, and no hedging that hides a fact ("probably", "should work") where the code gives the answer.
- **No invented numbers in explanations.** A number presented as the tool's result comes from a run or a test
  (`tests/Lib/RoutingTests.ahk`); an illustrative number is labelled as made up.

#### Permitted

- **Contractions** (`isn't`, `doesn't`, `it's`).
- **Imperative mood in procedures and fix instructions:** permitted and preferred.
- **Rhetorical questions and short asides** ("Why so strict?") that lead into an explanation.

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
