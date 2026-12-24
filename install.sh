#!/usr/bin/env bash
# install.sh: install the beautiful-doc skill for Claude Code and other AI agents.
#
# Safe to run again and again: each step checks the current state first and only
# changes what differs. Nothing it did not install is deleted; a foreign file or
# folder in the way is moved aside to <name>.bak.<timestamp>.
#
# Run ./install.sh --help for options.
set -euo pipefail

NAME="beautiful-doc"
REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SKILL_SRC="$REPO_DIR/skills/$NAME"
MARKER=".beautiful-doc-installed"
TEMPLATES_URL="https://github.com/thariqs/html-effectiveness"
BEGIN_MARK="<!-- BEGIN beautiful-doc (managed by install.sh) -->"
END_MARK="<!-- END beautiful-doc -->"

DOCS_HOME="${BEAUTIFUL_DOC_HOME:-$HOME/Documents/claude_docs}"
CLAUDE_DIR="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
CODEX_DIR="${CODEX_HOME:-$HOME/.codex}"
GEMINI_DIR="$HOME/.gemini"

MODE="link"          # link | copy (user-level installs)
TARGETS=""
PROJECT=""
TEMPLATES=1
REFRESH=0
UNINSTALL=0
DRY=0

usage() {
  cat <<EOF
Usage: ./install.sh [options]

Targets (default: auto-detect claude, codex and gemini, plus home):
  --claude            Claude Code skill: $CLAUDE_DIR/skills/$NAME
  --codex             OpenAI Codex CLI skill: $CODEX_DIR/skills/$NAME
  --gemini            Gemini CLI: /$NAME command in $GEMINI_DIR/commands
  --agents            Project: .agents/skills/$NAME plus a block in AGENTS.md
  --cursor            Project: .cursor/rules/$NAME.mdc (implies --agents)
  --zip               Build dist/$NAME.zip to upload in Claude.ai or Claude Desktop
                      (Settings > Capabilities > Skills)
  --home              Docs home and template gallery only
  --all               Every target above (project targets need --project)

Options:
  --project DIR       Project folder for --agents / --cursor (default: current dir)
  --docs-home DIR     Docs home (default: \$BEAUTIFUL_DOC_HOME or ~/Documents/claude_docs)
  --copy              Copy the skill instead of symlinking it (user-level targets)
  --no-templates      Do not clone the html-effectiveness template gallery
  --refresh-templates git pull the template gallery if it is already there
  --uninstall         Remove what this script installed (docs home is kept)
  --dry-run           Print the actions, change nothing
  -h, --help          This help
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    --claude|--codex|--gemini|--agents|--cursor|--zip|--home) TARGETS="$TARGETS ${1#--}" ;;
    --all) TARGETS="claude codex gemini agents cursor zip home" ;;
    --project) PROJECT="${2:?--project needs a folder}"; shift ;;
    --docs-home) DOCS_HOME="${2:?--docs-home needs a folder}"; shift ;;
    --copy) MODE="copy" ;;
    --no-templates) TEMPLATES=0 ;;
    --refresh-templates) REFRESH=1 ;;
    --uninstall) UNINSTALL=1 ;;
    --dry-run) DRY=1 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "unknown option: $1" >&2; usage >&2; exit 2 ;;
  esac
  shift
done

say()  { printf '  %s\n' "$*"; }
ok()   { printf '  \033[32mok\033[0m    %s\n' "$*"; }
did()  { if [ "$DRY" = 1 ]; then printf '  would %s\n' "$*"; else printf '  \033[33mdone\033[0m  %s\n' "$*"; fi; }
warn() { printf '  \033[31mwarn\033[0m  %s\n' "$*" >&2; }
run()  { if [ "$DRY" = 1 ]; then printf '  dry   %s\n' "$*"; else "$@"; fi; }
has()  { case " $TARGETS " in *" $1 "*) return 0 ;; *) return 1 ;; esac; }

[ -f "$SKILL_SRC/SKILL.md" ] || { echo "missing $SKILL_SRC/SKILL.md" >&2; exit 1; }

if [ -z "$TARGETS" ]; then
  { [ -d "$CLAUDE_DIR" ] || command -v claude >/dev/null 2>&1; } && TARGETS="$TARGETS claude"
  { [ -d "$CODEX_DIR" ]  || command -v codex  >/dev/null 2>&1; } && TARGETS="$TARGETS codex"
  { [ -d "$GEMINI_DIR" ] || command -v gemini >/dev/null 2>&1; } && TARGETS="$TARGETS gemini"
  [ "$UNINSTALL" = 0 ] && TARGETS="$TARGETS home"
  [ -n "${TARGETS// /}" ] || TARGETS="claude home"
fi
has cursor && ! has agents && TARGETS="$TARGETS agents"
PROJECT="${PROJECT:-$PWD}"

# Is this path something we installed (our symlink or a copy with our marker)?
ours() {
  local p="$1"
  if [ -L "$p" ]; then
    case "$(readlink "$p")" in "$SKILL_SRC"|"$SKILL_SRC/") return 0 ;; esac
    return 1
  fi
  [ -f "$p/$MARKER" ]
}

move_aside() {
  local p="$1" bak
  bak="$1.bak.$(date +%Y%m%d%H%M%S)"
  run mv "$p" "$bak"; warn "moved existing $p to $bak"
}

# Install the skill folder at $1, as a symlink ($2=link) or a copy ($2=copy).
place_skill() {
  local dest="$1" how="$2"
  run mkdir -p "$(dirname "$dest")"
  if [ "$how" = link ]; then
    if [ -L "$dest" ] && ours "$dest"; then ok "$dest (symlink up to date)"; return; fi
    if [ -e "$dest" ] || [ -L "$dest" ]; then
      if ours "$dest"; then run rm -rf "$dest"; else move_aside "$dest"; fi
    fi
    run ln -s "$SKILL_SRC" "$dest"; did "$dest -> $SKILL_SRC"
  else
    if [ -d "$dest" ] && [ ! -L "$dest" ] && ours "$dest" \
       && diff -rq -x "$MARKER" -x '__pycache__' "$SKILL_SRC" "$dest" >/dev/null 2>&1; then
      ok "$dest (copy up to date)"; return
    fi
    if [ -e "$dest" ] || [ -L "$dest" ]; then
      if ours "$dest"; then run rm -rf "$dest"; else move_aside "$dest"; fi
    fi
    run cp -R "$SKILL_SRC" "$dest"
    [ "$DRY" = 1 ] || { echo "installed from $REPO_DIR" > "$dest/$MARKER"; find "$dest" -name __pycache__ -prune -exec rm -rf {} +; }
    did "$dest (copied)"
  fi
}

remove_skill() {
  local dest="$1"
  if [ -e "$dest" ] || [ -L "$dest" ]; then
    if ours "$dest"; then run rm -rf "$dest"; did "removed $dest"
    else warn "left $dest alone (not installed by this script)"; fi
  else ok "$dest (not present)"; fi
}

# Write $2 to file $1 only when the content differs.
write_if_changed() {
  local f="$1" content="$2"
  if [ -f "$f" ] && [ "$(cat "$f")" = "$content" ]; then ok "$f (up to date)"; return; fi
  run mkdir -p "$(dirname "$f")"
  if [ "$DRY" = 1 ]; then say "dry   write $f"; else printf '%s\n' "$content" > "$f"; fi
  did "$f"
}

remove_file_if_ours() {
  local f="$1"
  if [ -f "$f" ] && grep -q "managed by beautiful-doc install.sh" "$f"; then run rm -f "$f"; did "removed $f"
  elif [ -f "$f" ]; then warn "left $f alone (not installed by this script)"
  else ok "$f (not present)"; fi
}

skill_body() { awk 'BEGIN{n=0} /^---[[:space:]]*$/ && n<2 {n++; next} n>=2 {print}' "$SKILL_SRC/SKILL.md"; }
skill_desc() { sed -n 's/^description: *"\{0,1\}\(.*[^"]\)"\{0,1\} *$/\1/p' "$SKILL_SRC/SKILL.md" | head -1; }

# Replace (or add, or remove when $2 is empty) the managed block in file $1.
set_block() {
  local f="$1" block="$2" tmp
  tmp="$(mktemp)"
  if [ -f "$f" ]; then
    awk -v b="$BEGIN_MARK" -v e="$END_MARK" '$0==b{skip=1; next} $0==e{skip=0; next} !skip{print}' "$f" > "$tmp"
  fi
  # trim trailing blank lines
  awk '{a[NR]=$0} END{n=NR; while(n>0 && a[n] ~ /^[[:space:]]*$/) n--; for(i=1;i<=n;i++) print a[i]}' "$tmp" > "$tmp.2"
  if [ -n "$block" ]; then
    { cat "$tmp.2"; [ -s "$tmp.2" ] && echo; echo "$BEGIN_MARK"; echo "$block"; echo "$END_MARK"; } > "$tmp"
  else
    cp "$tmp.2" "$tmp"
  fi
  if [ -f "$f" ] && cmp -s "$tmp" "$f"; then ok "$f (up to date)"
  elif [ -z "$block" ] && [ ! -f "$f" ]; then ok "$f (not present)"
  elif [ -z "$block" ] && [ ! -s "$tmp" ]; then run rm -f "$f"; did "removed $f (it only held the beautiful-doc block)"
  elif [ "$DRY" = 1 ]; then say "dry   update $f"
  else mkdir -p "$(dirname "$f")"; cp "$tmp" "$f"; did "$f"; fi
  rm -f "$tmp" "$tmp.2"
}

# ---------------------------------------------------------------- targets

do_claude() {
  echo "Claude Code"
  if [ "$UNINSTALL" = 1 ]; then remove_skill "$CLAUDE_DIR/skills/$NAME"; return; fi
  place_skill "$CLAUDE_DIR/skills/$NAME" "$MODE"
  say "use: /$NAME <topic>, or ask for a \"beautiful doc\""
}

do_codex() {
  echo "Codex CLI"
  if [ "$UNINSTALL" = 1 ]; then remove_skill "$CODEX_DIR/skills/$NAME"; return; fi
  place_skill "$CODEX_DIR/skills/$NAME" "$MODE"
}

do_gemini() {
  echo "Gemini CLI"
  local cmd="$GEMINI_DIR/commands/$NAME.toml" dir="$GEMINI_DIR/skills/$NAME"
  if [ "$UNINSTALL" = 1 ]; then remove_file_if_ours "$cmd"; remove_skill "$dir"; return; fi
  place_skill "$dir" "$MODE"
  if skill_body | grep -q "'''"; then warn "SKILL.md contains ''' and cannot be embedded in TOML"; return 1; fi
  local content
  content="# managed by beautiful-doc install.sh, re-run it to update
description = \"$(skill_desc | sed 's/"/\\"/g')\"
prompt = '''
You are running the beautiful-doc skill. Its folder is $dir
(helper scripts are in $dir/scripts). Follow it exactly.

$(skill_body)

User request: {{args}}
'''"
  write_if_changed "$cmd" "$content"
  say "use: /$NAME <topic>"
}

do_agents() {
  echo "Project agents ($PROJECT)"
  local dest="$PROJECT/.agents/skills/$NAME"
  if [ "$UNINSTALL" = 1 ]; then
    remove_skill "$dest"; set_block "$PROJECT/AGENTS.md" ""; return
  fi
  [ -d "$PROJECT" ] || { warn "no such project folder: $PROJECT"; return 1; }
  place_skill "$dest" copy
  set_block "$PROJECT/AGENTS.md" "## Skill: beautiful-doc

When the user asks for a report, explainer, audit, plan, incident write-up or a
\"beautiful doc\", read \`.agents/skills/$NAME/SKILL.md\` and follow it stage by stage.
Helper scripts live in \`.agents/skills/$NAME/scripts/\`."
}

do_cursor() {
  echo "Cursor ($PROJECT)"
  local f="$PROJECT/.cursor/rules/$NAME.mdc"
  if [ "$UNINSTALL" = 1 ]; then remove_file_if_ours "$f"; return; fi
  local desc; desc="$(skill_desc | sed 's/"/\\"/g')"
  write_if_changed "$f" "---
description: \"$desc\"
globs:
alwaysApply: false
---
<!-- managed by beautiful-doc install.sh, re-run it to update -->

When the user asks for a report, explainer, audit, plan, incident write-up or a
\"beautiful doc\", read \`.agents/skills/$NAME/SKILL.md\` and follow it stage by stage.
Helper scripts live in \`.agents/skills/$NAME/scripts/\`."
}

do_zip() {
  echo "Claude.ai upload bundle"
  local out="$REPO_DIR/dist/$NAME.zip"
  if [ "$UNINSTALL" = 1 ]; then
    if [ -f "$out" ]; then run rm -f "$out"; did "removed $out"; else ok "$out (not present)"; fi
    return
  fi
  command -v zip >/dev/null 2>&1 || { warn "zip not found, skipping"; return; }
  if [ "$DRY" = 1 ]; then say "dry   build $out"; return; fi
  local tmp; tmp="$(mktemp -d)"
  (cd "$REPO_DIR/skills" && zip -qrX "$tmp/$NAME.zip" "$NAME" -x '*/__pycache__/*' '*.pyc' '*/.DS_Store')
  if [ -f "$out" ] && cmp -s "$tmp/$NAME.zip" "$out"; then ok "$out (up to date)"
  else mkdir -p "$REPO_DIR/dist"; mv "$tmp/$NAME.zip" "$out"; did "$out"; fi
  rm -rf "$tmp"
  say "upload it in Claude.ai: Settings > Capabilities > Skills > Upload skill"
}

do_home() {
  echo "Docs home ($DOCS_HOME)"
  [ "$UNINSTALL" = 1 ] && { say "kept (your documents live here)"; return; }
  if [ -d "$DOCS_HOME" ]; then ok "$DOCS_HOME exists"; else run mkdir -p "$DOCS_HOME"; did "created $DOCS_HOME"; fi
  if [ -f "$DOCS_HOME/README.md" ]; then ok "$DOCS_HOME/README.md exists"
  else
    write_if_changed "$DOCS_HOME/README.md" "# Docs home

Documents built with the beautiful-doc skill. One folder per document; open its \`index.html\`.

| Date | Document | What it answers |
|---|---|---|"
  fi
  local fw="$DOCS_HOME/_framework/html-effectiveness"
  if [ "$TEMPLATES" = 0 ]; then say "template gallery skipped (--no-templates)"; return; fi
  if [ -d "$fw/.git" ]; then
    if [ "$REFRESH" = 1 ]; then
      run git -C "$fw" pull --ff-only --quiet && { [ "$DRY" = 1 ] || date -u +%Y-%m-%dT%H:%M:%SZ > "$fw/.fetched-at"; } && did "refreshed $fw"
    else ok "$fw (present; --refresh-templates to update)"; fi
  elif [ -e "$fw" ]; then
    ok "$fw (present, not a git clone; left as is)"
  elif command -v git >/dev/null 2>&1; then
    run mkdir -p "$DOCS_HOME/_framework"
    if run git clone --depth 1 --quiet "$TEMPLATES_URL" "$fw"; then
      [ "$DRY" = 1 ] || date -u +%Y-%m-%dT%H:%M:%SZ > "$fw/.fetched-at"
      did "cloned template gallery to $fw"
    else warn "could not clone $TEMPLATES_URL (offline?). The skill still works without it."; fi
  else warn "git not found; template gallery not fetched"; fi
}

# ---------------------------------------------------------------- main

[ "$UNINSTALL" = 1 ] && echo "beautiful-doc: uninstalling" || echo "beautiful-doc: installing from $REPO_DIR"
[ "$DRY" = 1 ] && echo "(dry run, nothing changes)"
for t in claude codex gemini agents cursor zip home; do
  if has "$t"; then "do_$t"; fi
done

if [ "$UNINSTALL" = 0 ]; then
  if python3 -c 'import playwright' >/dev/null 2>&1; then
    echo "Optional QA tools"; ok "playwright available for scripts/mobile_check.py"
  else
    echo "Optional QA tools"
    say "for the mobile overflow test: pip install playwright && playwright install chromium"
  fi
fi
echo "Finished."
