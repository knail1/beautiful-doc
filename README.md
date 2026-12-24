# beautiful-doc

An AI skill that turns a topic, notes, a draft, a file or a URL into a polished, single-file HTML document that people actually read: plain-language prose, WSJ-style charts, a little deadpan humor, and an ELI5 tab. Works with Claude Code, Claude.ai / Claude Desktop, Codex CLI, Gemini CLI, Cursor, and any agent that reads `AGENTS.md`.

## Why

Past about 100 lines, Markdown goes unread. HTML can hold comparison tables, diagrams, color, sliders, collapsible detail and a shareable link ("The Unreasonable Effectiveness of HTML", Thariq Shihipar, Claude Code team). This skill gives an agent a fixed, checkable pipeline for producing that kind of page, instead of hoping it gets the styling right.

## What the skill does

| Stage | What happens |
|---|---|
| 1. Format and template | Picks HTML, Markdown or docx, then the best starting template from the [html-effectiveness](https://github.com/thariqs/html-effectiveness) gallery (status report, incident report, explainer, plan, PR write-up, ...). |
| 2. Facts first | Plain draft, every claim traced to a source, facts list kept for QA. |
| 3. ai-wipe | Strips AI-writing tells (uses the `ai-wipe` skill if installed, otherwise its rules by hand). |
| 4. STE-style rewrite | ASD-STE100 structure: one idea per sentence, 20/25-word limits, active voice, consistent terms, WARNING/CAUTION boxes. |
| 5. Flow review | Answer first, bridges only where needed, ends on the last useful fact. |
| 6. Build | One self-contained HTML file in your docs home: stat band, tabs (**The document** / **ELI5**), hand-written SVG charts, data toggles, dark mode, print styles, phone-safe layout. |
| 7. QA | Visible-text scan, fact check, STE spot check, Playwright mobile overflow test at 320 to 414 px, accessibility basics. |
| 8. Deliver | Saves `<docs home>/<slug>/index.html` + `README.md` + `data/`, indexes it, opens it, and publishes an artifact when the host supports it. |

Every document lands in one place, `~/Documents/claude_docs` by default:

```
~/Documents/claude_docs/
├── README.md                       index of every document
├── _framework/html-effectiveness/  template gallery (cloned once by install.sh)
└── <topic-slug>/
    ├── README.md
    ├── index.html
    └── data/
```

Set `BEAUTIFUL_DOC_HOME` to use a different folder.

## Install

```bash
git clone https://github.com/knail1/beautiful-doc.git
cd beautiful-doc
./install.sh
```

With no options, `install.sh` detects which agents you have (`~/.claude`, `~/.codex`, `~/.gemini` or their CLIs), installs the skill for each, creates the docs home and clones the template gallery. It is idempotent: run it as often as you like. Each step checks the current state and prints `ok` when nothing needs to change. It never deletes something it did not install; a foreign file in the way is moved to `<name>.bak.<timestamp>`.

User-level installs are symlinks to this repo, so `git pull` updates the skill everywhere. Use `--copy` if you plan to move or delete the clone.

### Per agent

| Agent | Command | Result |
|---|---|---|
| Claude Code | `./install.sh --claude` | `~/.claude/skills/beautiful-doc` (run `/beautiful-doc <topic>` or ask for a "beautiful doc") |
| Claude Code, as a plugin | `/plugin marketplace add knail1/beautiful-doc` then `/plugin install beautiful-doc@beautiful-doc` | Plugin install, no script needed. Run `./install.sh --home` once for the docs home and templates. |
| Claude.ai / Claude Desktop | `./install.sh --zip` | `dist/beautiful-doc.zip`. Upload it in Settings > Capabilities > Skills. |
| Codex CLI | `./install.sh --codex` | `~/.codex/skills/beautiful-doc` (honors `CODEX_HOME`) |
| Gemini CLI | `./install.sh --gemini` | `/beautiful-doc` command in `~/.gemini/commands/` plus the skill folder |
| Cursor | `./install.sh --cursor --project /path/to/repo` | `.cursor/rules/beautiful-doc.mdc` plus `.agents/skills/beautiful-doc/` |
| Any `AGENTS.md` agent | `./install.sh --agents --project /path/to/repo` | `.agents/skills/beautiful-doc/` plus a managed block in `AGENTS.md` |
| Anything else | paste `skills/beautiful-doc/SKILL.md` into the system prompt or custom instructions | |

### Options

```
--all                 every target (project targets use --project, default: current dir)
--project DIR         folder for --agents / --cursor
--docs-home DIR       docs home (default: $BEAUTIFUL_DOC_HOME or ~/Documents/claude_docs)
--copy                copy instead of symlink for user-level targets
--no-templates        skip cloning the template gallery
--refresh-templates   git pull the gallery if it is already there
--uninstall           remove what install.sh installed (your docs home is kept)
--dry-run             print the actions, change nothing
```

### Optional QA dependency

The mobile overflow test needs Playwright:

```bash
pip install playwright && playwright install chromium
```

Without it the skill still runs and says in its notes that the check was manual.

## Helper scripts

Both ship inside the skill folder so every agent can find them.

- `scripts/text_scan.py FILE` extracts the visible text of an HTML page (or reads Markdown) and flags em dashes, placeholders, AI vocabulary, stock phrases, sentences over 25 words and paragraphs over 6 sentences. Standard library only.
- `scripts/mobile_check.py PAGE.html` loads every tab at 320, 360, 375, 390 and 414 px, with the page's fonts and with a wide fallback serif, and lists each element that crosses the viewport edge. It saves a phone screenshot of the longest paragraph to `data/qa/`.

## Repo layout

```
.claude-plugin/          plugin.json and marketplace.json for Claude Code
skills/beautiful-doc/
├── SKILL.md             the skill (agent-neutral)
└── scripts/             text_scan.py, mobile_check.py
install.sh               idempotent installer for every target above
```

## Credits

- Template gallery and the core argument: [thariqs/html-effectiveness](https://github.com/thariqs/html-effectiveness).
- Plain-language rules: [ASD-STE100 Simplified Technical English](https://www.asd-ste100.org/). The skill produces STE-style text; it does not claim full compliance without the official dictionary.

## License

MIT. See [LICENSE](LICENSE).
