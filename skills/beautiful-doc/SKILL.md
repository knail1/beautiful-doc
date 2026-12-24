---
name: beautiful-doc
description: "Turn a topic or draft into a polished single-file HTML doc saved in a local docs home: picks format and template, runs ai-wipe, rewrites in ASD-STE100, reviews flow, adds WSJ-style charts, deadpan humor and an ELI5 tab, then QA-checks it on phone widths. Use for reports, explainers, audits, plans, incident write-ups, or when the user says beautiful doc / beautiful doco."
---

# beautiful-doc

Turn raw material (a topic, notes, a draft, a file, a URL) into a document people actually read. The method follows Thariq Shihipar's argument in "The Unreasonable Effectiveness of HTML" (Claude Code team, May 2026): past roughly 100 lines, long Markdown goes unread, while HTML can hold tables, diagrams, color, interactivity and a shareable link. The pipeline adds plain-language discipline (ASD-STE100), human-sounding prose (ai-wipe), editorial visuals from a proven template gallery, dry humor and an ELI5 tab. Every document lands in one local docs home, so the user can find it again.

Run the stages in order. Do not skip the review and QA stages because earlier stages "felt fine".

## Paths

- **Docs home:** `$BEAUTIFUL_DOC_HOME` if set, else `~/Documents/claude_docs`.
- **Template gallery:** `<docs home>/_framework/html-effectiveness/` (a clone of <https://github.com/thariqs/html-effectiveness>). `install.sh` fetches it once. Read templates from disk. Do not re-fetch unless the user asks. If it is missing, run:
  `git clone --depth 1 https://github.com/thariqs/html-effectiveness "<docs home>/_framework/html-effectiveness"`
  If there is no network, build from the design tokens in Stage 6 without a template.
- **Helper scripts:** `scripts/` next to this file.
  - `scripts/text_scan.py PAGE.html` extracts visible text and flags em dashes, placeholders, AI-vocabulary, stock phrases, long sentences and long paragraphs.
  - `scripts/mobile_check.py PAGE.html` runs the Playwright mobile overflow test (needs `pip install playwright && playwright install chromium`).

## Inputs and options

Accept: pasted text, an attached file, a path, a URL, or just a topic. Honor these if the user states them:

- Audience and purpose (who reads it, what they do after reading it). If missing, infer it and state the guess in one line.
- Format override: "markdown", "docx", "pdf", "slides".
- "no jokes" or "more jokes". Default humor level: low, deadpan only.
- "strict STE": full vocabulary discipline. Default: STE structural rules plus plain vocabulary.
- "no ELI5": drop the second tab.
- Voice sample: pass it to ai-wipe.
- Output location: a path the user names overrides the docs home.

If the topic is too thin to write anything specific, ask one short question. Otherwise start.

## Stage 1. Pick the format and template

Decide the format before writing. Use this test, in order:

1. The user named a format: use it.
2. Under about 100 lines, linear, and will live in a repo or be diffed: Markdown.
3. Needs comparison grids, diagrams, charts, sliders, collapsible detail, or will be shared by link: single-file HTML.
4. Must be signed, printed to a strict layout, or edited by others in Word: docx, and tell the user the visuals and ELI5 tab will degrade to static figures and an appendix.
5. Default for anything long or visual: single-file HTML.

State the choice and the reason in one line. Known HTML costs (more tokens, noisier diffs, harder hand-editing) are acceptable because the output is a reading document, not a source file. Say so only if the user pushes back.

For HTML, pick the starting template. `index.html` in the gallery lists all of them. The shortlist:

| If the deliverable is... | Start from |
|---|---|
| Weighing options or approaches | `01-exploration-code-approaches.html` |
| Visual direction comparison | `02-exploration-visual-designs.html` |
| Reviewing a diff or PR | `03-code-review-pr.html` |
| Explaining how existing code works | `04-code-understanding.html` |
| Design system or tokens | `05-design-system.html` |
| Component variants | `06-component-variants.html` |
| Motion or interaction prototype | `07-prototype-animation.html`, `08-prototype-interaction.html` |
| A deck | `09-slide-deck.html` |
| Diagrams, illustration-heavy | `10-svg-illustrations.html`, `13-flowchart-diagram.html` |
| Findings, metrics, an audit, a status update | `11-status-report.html` |
| Post-mortem, something went wrong | `12-incident-report.html` |
| Teaching a feature or concept | `14-research-feature-explainer.html`, `15-research-concept-explainer.html` |
| A plan with phases and owners | `16-implementation-plan.html` |
| Narrative write-up of work done | `17-pr-writeup.html` |
| An interactive tool the user will click | `18-editor-triage-board.html`, `19-editor-feature-flags.html`, `20-editor-prompt-tuner.html` |

Analyses and audits (storage, cost, usage, inventory) use `11`. When the piece reports findings and also prescribes work, take the stat band and findings list from `11` and the phased-plan blocks from `16`.

## Stage 2. Draft facts first

Write a plain content draft with no styling and no jokes. Gather sources if the topic needs current facts (search, fetch). Rules:

- Every number, date, name and claim must trace to the user's material or a cited source. Never invent.
- Mark candidate chart data as you go: any comparison, trend, ranking or distribution with real numbers.
- Keep a facts list (claim, source) for the QA stage. Save raw data, command output and the facts list in the document's `data/` folder.
- Lead with the answer: decide the 3 or 4 headline numbers for the stat band now.

## Stage 3. ai-wipe

Run the ai-wipe skill on the draft if your environment has it (in Claude Code: Skill tool, `ai-wipe`). Use register: report or technical doc. Honor "keep markdown" because the draft is still source text. If ai-wipe is not available, apply its core rules by hand: no em dashes, no significance inflation, no "-ing" analysis tails, no staged run-ups, plain "is" and "has", specifics over adjectives, uneven rhythm.

Keep the cleaned text as the working copy.

## Stage 4. Rewrite in ASD-STE100

Rewrite the working copy in Simplified Technical English style. The official specification and dictionary are free at asd-ste100.org. Without the dictionary open, you can follow the structural rules and plain vocabulary but you cannot claim full compliance. Say "STE-style" unless the user supplied the dictionary.

Apply these rules:

- One idea per sentence. Procedural sentences: 20 words or fewer. Descriptive sentences: 25 words or fewer.
- Paragraphs: 6 sentences or fewer. One topic per paragraph.
- Procedures: one instruction per sentence, imperative mood, numbered steps, active voice.
- Use active voice in general. Passive only when the actor is unknown or unimportant.
- Use only past, present and future simple tenses. Avoid the perfect forms and "would" or "could" hedges.
- Keep articles (a, an, the) and demonstratives. Do not drop them to save words.
- Use one word for one meaning, and use the same word for the same thing every time. Do not synonym-cycle. Technical names stay as they are.
- Prefer short, common words: "use" not "utilize", "start" not "commence", "help" not "facilitate".
- Avoid phrasal verbs with idiomatic meaning, slang, and figures of speech in the main body.
- Avoid noun stacks longer than three nouns. Break them with "of" or a verb.
- Warnings and cautions go first in the step they apply to, in a distinct box, with the consequence stated. Use WARNING for risk of injury or serious loss, CAUTION for risk of damage. Never put jokes in them.
- No contractions in procedures.

Tension with ai-wipe: STE caps sentence length, ai-wipe wants varied rhythm. Resolve it by varying length between 3 and 25 words, mixing short declaratives with fuller sentences, and varying how sentences open. Do not let STE regress the text into a template (every sentence the same shape).

After the rewrite, re-run a quick scan (`scripts/text_scan.py` works on Markdown and plain text too) and fix new tells introduced by the rewrite.

## Stage 5. Review for flow

Read the STE draft as a first-time reader. Check:

- Does the opening say what this is and why the reader should care, in two sentences?
- Does each section follow from the one before? Add a bridge sentence only where the jump is real.
- Is any section a list of fragments that should be a paragraph, or the reverse?
- Is anything repeated? Cut the weaker copy.
- Is the order right for the reader's task (answer first, detail after)? The reader must not scroll to learn the conclusion.
- Are recommendations ordered by payoff, and does each one state what to do, what it costs, and what it gets back, with the real number?
- Does it end on the last useful fact or action, not on a moral?
- Does STE make any passage choppy? Merge two short related sentences, as long as the limit holds.

Make the edits. Do not add new claims in this stage.

## Stage 6. Build the HTML

Load the dataviz skill before writing any chart code, and a frontend-design skill if available, for typography and layout. Build one self-contained HTML file: inline CSS and JS, no build step, no `fetch()`. It must render correctly from `file://` with the network off. Prefer hand-written SVG and CSS bars. Only if a chart truly needs a library, load it from cdnjs.cloudflare.com or cdn.jsdelivr.net/npm, and say so in the notes, because the page then needs the network.

### Where it goes

One directory per document, kebab-case, under the docs home:

```
<docs home>/<topic-slug>/
├── README.md      what this is, the date, what it covers, where the data came from, how to open it
├── index.html     the document
└── data/          raw output, scripts, CSVs and the facts list the doc was built from
```

Append one row to `<docs home>/README.md` (create it with a heading and a table if missing) so the home stays an index of what lives there. Do not add a second row for the same slug: update the existing row.

### Design language

Copy the chosen template's `<style>` block essentially intact and replace the body. The design language is the point. Keep these:

- **Tokens.** `--ivory: #FAF9F5`, `--slate: #141413`, `--clay: #D97757`, `--oat: #E3DACC`, `--olive: #788C5D`, `--rust: #B04A3F`, the gray ramp, and the `--serif` / `--sans` / `--mono` trio. Serif for headings and big numbers, sans for prose, mono for labels, IDs, paths and figures.
- **Page frame.** `max-width: 860px` centered, generous top padding, `52px` between sections, a hairline `hr.rule` under each `h2`.
- **Restraint with color.** Clay for the one thing that needs attention, olive for good news, rust for a real problem. Never more than one accent per section.
- **Dark mode.** Define the full light palette on bare `:root` first, then override tokens in `@media (prefers-color-scheme: dark)` and for `[data-theme="dark"]`; honor `[data-theme="light"]` too. Set `color-scheme`.

### Page structure

- Masthead: serif headline, one-line deck, byline or date, reading time.
- Stat band of 3 or 4 headline numbers directly under the masthead, then the finding, then the detail.
- Tab bar with two tabs: **The document** and **ELI5**. Tabs must work with keyboard (arrow keys, Enter) and be accessible (role=tablist, aria-selected). Remember the active tab in a URL hash.
- Optional sticky table of contents for documents with 4 or more sections.
- Collapsible details (details/summary) for appendix material, long tables and method notes.
- Print stylesheet: hide tabs, show both tabs' content in sequence, keep figures whole.
- Respect prefers-color-scheme and prefers-reduced-motion.

### Mobile fit (the page must never scroll sideways)

Phone readers see the page at 320 to 430px wide, usually with a wider system serif (Iowan Old Style on iPhone) than the build machine has. One long unbreakable word is enough to push the whole column past the screen. Build these in from the start:

- `*{box-sizing:border-box;min-width:0}` and `html,body{overflow-x:clip}`.
- Grid and flex tracks use `minmax(0,1fr)`, never a bare `1fr` or `auto`, for any column that holds text or figures. Grids collapse under `@media (max-width: 720px)`.
- Text containers (p, li, figcaption, td, callouts) get `overflow-wrap:anywhere`. Long dotted names (file, class, package, domain names over about 18 characters) get `<wbr>` after each dot so they break at the dots, not mid-word. Never add `<wbr>` inside tags or URLs.
- Figures are `width:100%;max-width:100%` below the desktop breakpoint. Do not size them with `100vw` or `calc(100vw - Npx)`. A wide breakout width only at the desktop breakpoint.
- A wide diagram that is unreadable when scaled to a phone scrolls inside its own box (`overflow-x:auto` on the figure frame, the SVG at a fixed readable width, and a one-line "Scroll sideways to see the full figure" hint). The page itself never scrolls sideways.
- Inputs and buttons: `max-width:100%`, flex rows wrap, range sliders use `flex:1 1 160px`, not a fixed `min-width`.
- Under 640px: side padding 16px, body text 17 to 18px.
- Tables sit in an `overflow-x:auto` wrapper.

### WSJ-style visuals

Editorial, restrained, information first. Rules:

- Headline states the finding, not the topic ("Patching lags exploitation by 11 days", not "Patch timing"). Use only findings the data supports.
- Subtitle gives the unit and period. Source line under every chart, with the date.
- Direct labels on lines and bars instead of legends when possible. Annotate the one or two points that matter with a short callout and a thin leader line.
- Ink on paper: slate and the gray ramp for data, clay as the one story accent, a second accent (olive or rust) only if needed. No gradients, no 3D, no drop shadows, no chart borders. Light horizontal gridlines only.
- Chart types by job: line for trends, dot plot or sorted bars for rankings, slope chart for before and after, small multiples for many groups, strip or histogram for distributions. A horizontal bar with a mono label and a right-aligned figure beats a pie chart. Avoid pie and donut charts.
- Include a stipple or hedcut-style illustration only if you can make an original one. Never reproduce a real person's likeness, a logo, or copyrighted art. Otherwise use clean diagrams.
- Figures get a number and a caption ("Figure 2.").

### Interactive plots and visualizations

Add interactivity only where it helps the reader answer a question:

- Hover or focus tooltips with exact values.
- A slider, toggle or dropdown to change a scenario, with the result updating live and the default state telling the main story with no interaction.
- Click a legend item or label to highlight a series.
- A "show the data" table toggle under every chart. This is also the accessible fallback.
- A "copy data as CSV" button where the data is original.

Keep every chart readable with scripts disabled by including the key number in the caption text. Clamp slider ranges so they cannot produce nonsense values. Use real data only. If a figure is estimated, label it as an estimate in the document. If the data is illustrative, label the chart "Illustrative" in the title area. If data was unavailable, say so rather than leave a confident-looking gap.

### Deadpan humor

Add it after the visuals exist. Rules:

- Dry, understated, straight-faced. State absurd facts plainly and let them sit. No exclamation marks, no emoji, no "lol", no puns, no winking at the reader.
- Good homes for it: figure captions, chart annotations, footnotes, section decks, the empty or error state of an interactive control, the closing line of the ELI5 tab.
- Budget: about one joke per 400 words. Fewer is fine. Never two in a row.
- Each joke must be true to the facts and must not mock a person or group. Do not joke about victims, harm, or anyone's real incident.
- Jokes stay out of WARNING and CAUTION boxes, procedure steps, and the first paragraph.
- Keep jokes STE-clean: short, active, literal words. The humor comes from understatement, not from wordplay.
- Run the topic-swap test: if the joke would work on any topic, it is filler. Rewrite or cut.

Example of the register: a caption reading "Figure 3. Median time to patch: 38 days. Median time to exploit: 5. The attackers are, by any measure, punctual."

### ELI5 tab

A full second view, not a footnote. Content:

- A plain-language explanation of the whole idea in about 150 to 300 words, as if to a smart 12 year old. Concrete everyday analogy first, then map each part of the analogy to the real thing. Use short words. No jargon, or define it the first time in plain words.
- "Three things to remember" (three only if there are really three).
- One small interactive or diagram that shows the idea with the analogy, if it fits.
- A "Where to read more" pointer to the matching sections of the main tab, as anchor links that switch tabs.
- State honestly where the analogy breaks down, in one sentence.

The ELI5 text must still be accurate. Simplify, do not distort. It follows the ai-wipe rules and STE structural rules too, but may be warmer and more conversational than the main tab. Deadpan humor is welcome here at the same budget.

## Stage 7. Final ai-wipe and QA

All added copy (captions, annotations, jokes, ELI5, UI text) is new text, so check the full visible text of the page:

1. Run `python3 scripts/text_scan.py <docs home>/<slug>/index.html`. Targets: zero em dashes, zero placeholders, no AI-vocabulary clusters, no stock phrases. Fix and re-scan, at most two loops. Run the ai-wipe skill on any passage the scan flags, if available.
2. Fact check: compare every number, date and name on the page, including chart data and annotations, against the facts list from Stage 2. Fix mismatches.
3. STE spot check: the scan lists sentences over 25 words and paragraphs over 6 sentences. Also look for passive procedures. Fix.
4. Open the page. If a browser or artifact preview tool is available, look at it at desktop and phone widths. Otherwise at least parse the HTML and run the JS headless for console errors. Confirm both tabs render, every chart draws, every control works, the data toggles work, and print view shows everything.
5. Mobile overflow test, required. Run `python3 scripts/mobile_check.py <docs home>/<slug>/index.html`. It loads each tab at widths 320, 360, 375, 390 and 414 as a mobile device, once with the page's own fonts and once with a wide fallback serif forced on the body, compares `scrollWidth` to `clientWidth`, and lists every element that crosses the viewport edge (ignoring elements inside a figure's own scroll box). Pass only when every run is clean. Do not rely on `overflow-x:clip` to hide a failure. Then look at the phone screenshot it saves of the longest paragraph and check that long names break at sensible points. If Playwright is not installed, say so in the notes and do the closest manual check.
6. Accessibility basics: text contrast, alt text or aria-label on each figure, keyboard operation of tabs and controls, no information carried by color alone.

## Stage 8. Deliver

- Save to `<docs home>/<slug>/index.html` with its `README.md`, `data/`, and the home index row.
- Open it for the user when you can (`open` on macOS, `xdg-open` on Linux, `start` on Windows) and give the full path.
- If an artifact or page-publishing tool is available, also publish the HTML there and give the link. Artifacts start private.
- If the user chose Markdown, docx or PDF in Stage 1, deliver that format in the same folder, and say in one line which features were reduced.
- If the document makes recommendations, restate the top one or two in the reply. The user should not have to open the file to learn the headline.
- After that, add at most four short notes: assumptions made, data that is illustrative, claims that need a source, and the format reason if it was not obvious. No recap of the stages.
- Do not call the text undetectable or fully STE-compliant. Say "STE-style" unless the official dictionary was applied.

## Ground rules

1. Fidelity beats style. No stage may change a fact, number or caveat from the source.
2. Never invent data, quotes, sources, or incidents to make a chart or joke work.
3. No em dashes anywhere in output, including captions and UI text.
4. Humor never touches safety, harm, or real victims.
5. If a stage cannot run (a tool or skill is missing), do the closest manual version, and say which stage was manual in the notes.
