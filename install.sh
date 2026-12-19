#!/usr/bin/env bash
set -euo pipefail

REPO_URL="https://github.com/tomimor/skills"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

SKILLS=(
  "pr-dashboard:PR status overview for your open PRs"
  "miguel-review:Opinionated code review (minimal diffs, deletions over additions)"
  "gh-pr-comment-assistant:Analyze and plan fixes for PR review comments"
  "gh-issue-creator:Create GitHub issues from bug/feature/tech-debt templates"
  "gh-pr-description-updater:Read or update PR descriptions using repo template"
  "verify-pr:Three-phase PR verification (code review, test plan, upstream assumptions)"
  "writing-voice:Direct, personal writing style with AI-slop blacklist"
  "grill-me:Interview the user relentlessly about a plan or design, one question at a time"
  "improve-prompt:Critique and rewrite a prompt using general prompt engineering best practices"
  "create-skill:Guide for authoring and auditing agent skills (forked from Cursor built-in)"
  "git-worktrees:Worktree workflow so parallel agent chats stop colliding on branches"
  "meta-ads-bulk-creator:Build Meta Ads Manager bulk-import files (.xlsx + Unicode .txt) from a YAML brief"
  "gh-pr-list:Numbered Slack message of your non-draft open PRs in the current repo"
  "gh-issue-triage:Pick the top 3 AI-ready issues in the current repo with a kickoff prompt for each"
  "review-pr:Review a teammate's PR and emit copy-paste-ready, senior-level comments"
  "investigate:Systematic root-cause debugging (no fix until the cause is confirmed) -- adapted from gstack"
  "benchmark:Performance regression detection for web pages (Core Web Vitals, bundles, baselines) -- adapted from gstack"
  "blazing-fast-web:Make a web app measurably faster (re-renders, bundle, caching, N+1, assets), measuring before/after each fix"
  "office-hours:YC-style premise interrogation and design partner. No code -- ends with an assignment -- adapted from gstack"
  "verification-before-completion:Gate that forces fresh proof before any 'done' claim -- adapted from obra/superpowers"
  "qa-manual:Drive a web feature in a real browser through happy path + edges, produce evidence"
  "agent-guide-bootstrap:Bootstrap AGENTS.md + .agents/ guide system for a repo (progressive disclosure)"
  "governance-message:Slack-ready governance proposal summary from a single proposal URL"
  "teach:Stateful multi-session teaching workspace (mission, resources, HTML lessons) -- adapted from mattpocock/skills"
  "save-and-archive:Land worktree work onto main (commit, sync, check, ff-merge, push, cleanup) for solo projects"
  "whats-missing:Surface the single most important blindspot in a plan or decision -- not a list, the one piece that changes the call"
  "ui-review:Parallel frontend UI review (typography, layout, a11y, responsiveness, copy, polish) -- prioritized small fixes, never rewrites"
  "grid-review:Read-only audit of a page's layout grid (column adherence, baseline rhythm, optical alignment) with a critique"
  "update-branch:Pull the latest from main and merge it into the current working branch"
  "loop-cve-audit:Iterative CVE remediation loop -- scan, prove reachability, fix smallest-first, re-verify, repeat"
  "loop-react-doctor:Drive every React app to a verified react-doctor 100/100 (latest at run start), one root cause per iteration"
  "share-ready:Audit + fully configure link previews (OG, Twitter cards) and browser presentation (favicons, manifest), generate assets, verify locally"
  "seo-geo-audit:Technical SEO/GEO audit + fixes (crawlability, sitemaps, robots + AI crawlers, canonicals, structured data, rendering) with a scripted live-site auditor"
  "writing-google-style:Write and review developer docs in Google style, with a fence-aware violation scanner"
  "footer-design:Pick a footer from footer.design (bundled layout index of ~780 footers, contact sheet), then rebuild it in your stack"
)

VENDOR_SKILLS=(
  "impeccable:pbakaus/impeccable:.claude/skills:impeccable"
  "remotion:remotion-dev/skills:skills:remotion-best-practices"
  "improve:shadcn/improve:skills:improve"
  "emil:emilkowalski/skill:skills:review-animations,emil-design-eng,animation-vocabulary,apple-design"
  "cloudflare:cloudflare/skills:skills:agents-sdk,basin,cf-cli,cloudflare,cloudflare-email-service,cloudflare-one,cloudflare-one-migrations,durable-objects,k2,nextjs-on-cloudflare,sandbox-migrate-to-next,sandbox-next,sandbox-stable,turnstile-spin,web-perf,workers-best-practices,workers-profiling,wrangler"
  "jakubkrehel:jakubkrehel/skills:skills:state-machine,break,variant"
  "anatomy:wheresryan22/anatomy:."
  "snapcn:snapcndev/snapcn:skills:snapcn,remotion-product-demo,remotion-launch-video"
  "agent-browser:vercel-labs/agent-browser:skill-data:modern-web-guidance"
)

# Paths (relative to the repo root, matched as prefixes) allowed to contain the
# em dash that AGENTS.md bans from own prose: scraped data, test fixtures, the
# skill that follows Google style, and writing-voice until its rewrite lands.
EM_DASH_EXEMPT=(
  "skills/writing-google-style/"
  "skills/writing-voice/SKILL.md"
  "skills/footer-design/data/"
  "skills/footer-design/evals/"
)

TARGET_DIR=""
INSTALL_ALL=false
SINGLE_SKILL=""
FORCE=false
UPDATE=false
NO_PR=false
UPDATE_VENDOR=false
VENDOR_FAILED=0
VENDOR_PENDING=false
VENDOR_ONLY=()
SYMLINK=false
CHECK=false
SELF=false
SOURCE_DIR=""
CLEANUP_TMP=""
LINK_NEW=""
LINK_MISSING=""
SELECTED_SKILLS=()
EXISTING_POLICY=ask   # what to do with a skill already in the target: ask | overwrite | skip
INSTALL_RESULT=""

# ── Terminal UI ──────────────────────────────────────────────────────────────
# One accent color plus green/yellow/red for outcomes, all from the terminal's
# own palette. Colors, spinners and progress bars need stdout to be a terminal. Arrow-key
# menus also need a keyboard, read from /dev/tty (fd 3) so they still work under
# `curl ... | bash`, where stdin is the script itself. Piped and CI output stays
# plain text with no escape codes.
IS_TTY=false
INTERACTIVE=false
CURSOR_HIDDEN=false
BANNER_SHOWN="${SKILLS_BANNER_SHOWN:-false}"   # true when a pulled script takes over mid-run
SPIN_TMP=""
STTY_SAVED=""
RUN_OUT=""
KEY=""
MENU_INDEX=0
PICKED=""
TERM_ROWS=24
TERM_COLS=80
C_BOLD="" C_DIM="" C_GREEN="" C_YELLOW="" C_RED="" C_ACCENT="" C_RESET=""
if [[ -t 1 && "${TERM:-dumb}" != dumb ]]; then
  IS_TTY=true
  if [[ -z "${NO_COLOR:-}" ]]; then
    C_BOLD=$'\033[1m' C_DIM=$'\033[2m' C_GREEN=$'\033[32m' C_YELLOW=$'\033[33m'
    C_RED=$'\033[31m' C_ACCENT=$'\033[36m' C_RESET=$'\033[0m'
  fi
  if (: </dev/tty) 2>/dev/null; then
    exec 3</dev/tty
    INTERACTIVE=true
  fi
fi

# Keys pressed while a spinner runs would be echoed across it, so echo is
# switched off for its duration. They stay queued for the next menu.
mute_keys() {
  [[ "$INTERACTIVE" = true ]] || return 0
  STTY_SAVED=$(stty -g <&3 2>/dev/null || true)
  stty -echo <&3 2>/dev/null || true
}

unmute_keys() {
  if [[ -n "$STTY_SAVED" ]]; then stty "$STTY_SAVED" <&3 2>/dev/null || true; fi
  STTY_SAVED=""
}

cleanup() {
  unmute_keys
  if [[ "$CURSOR_HIDDEN" = true ]]; then printf '\033[?25h'; fi
  if [[ -n "$SPIN_TMP" ]]; then rm -f "$SPIN_TMP"; fi
  if [[ -n "$CLEANUP_TMP" ]]; then rm -rf "$CLEANUP_TMP"; fi
}
trap cleanup EXIT
trap 'echo ""; exit 130' INT

hide_cursor() { printf '\033[?25l'; CURSOR_HIDDEN=true; }
show_cursor() { printf '\033[?25h'; CURSOR_HIDDEN=false; }

ok()   { echo "  ${C_GREEN}✓${C_RESET} $1"; }
warn() { echo "  ${C_YELLOW}!${C_RESET} $1" >&2; }

# "~/x" for a path under $HOME. Built by hand: a "~" in a ${var/pat/repl}
# replacement is tilde-expanded straight back by some bash versions.
tilde() {
  if [[ "$1" == "$HOME"/* ]]; then printf '~%s' "${1#"$HOME"}"; else printf '%s' "$1"; fi
}

# Pads $1 with spaces to $2 columns. printf's own %-Ns counts bytes, and so
# does ${#1} outside a UTF-8 locale, so the arrow is measured as one ASCII char.
pad() {
  local plain="${1//→/-}"
  local n=$(( $2 - ${#plain} ))
  if (( n > 0 )); then printf '%s%*s' "$1" "$n" ""; else printf '%s' "$1"; fi
}

# Cuts $1 down to $2 characters, marking the cut.
fit() {
  if (( ${#1} > $2 )); then printf '%s...' "${1:0:$(( $2 > 3 ? $2 - 3 : 0 ))}"; else printf '%s' "$1"; fi
}

# Reads the terminal size into TERM_ROWS and TERM_COLS; 24x80 when unknown.
term_size() {
  local size
  [[ "$INTERACTIVE" = true ]] || return 0
  if size=$(stty size <&3 2>/dev/null) && [[ "$size" == *" "* ]]; then
    TERM_ROWS=${size% *}
    TERM_COLS=${size#* }
  fi
}

# The wordmark with a line saying what this run does. Terminal only, once per run.
banner() {
  if [[ "$IS_TTY" = false || "$BANNER_SHOWN" = true ]]; then return 0; fi
  BANNER_SHOWN=true
  local doing="${1:-Agent skills for Cursor and Claude Code}"
  local stats="${#SKILLS[@]} own skills · ${#VENDOR_SKILLS[@]} vendor packs"
  term_size
  if (( TERM_COLS < 66 )); then doing="" stats=""; fi
  echo ""
  echo "  ${C_ACCENT}█▀ █▄▀ █ █   █   █▀${C_RESET}   ${C_BOLD}$doing${C_RESET}"
  echo "  ${C_ACCENT}▄█ █ █ █ █▄▄ █▄▄ ▄█${C_RESET}   ${C_DIM}$stats${C_RESET}"
  echo ""
}

finish() {
  local took=""
  if (( SECONDS >= 2 )); then took=" ${C_DIM}in ${SECONDS}s${C_RESET}"; fi
  echo ""
  if [[ "$IS_TTY" = true ]]; then
    echo "  ${C_GREEN}${C_BOLD}Done${C_RESET}$took"
  else
    echo "Done."
  fi
}

# Runs "${@:2}" behind a spinner labelled $1. The command's output lands in
# RUN_OUT and its exit status is returned. Without a terminal it just runs.
spin() {
  local label="$1"; shift
  local status=0
  if [[ "$IS_TTY" = false ]]; then
    RUN_OUT=$("$@" 2>&1) || status=$?
    return $status
  fi

  local -a frames=(⠋ ⠙ ⠹ ⠸ ⠼ ⠴ ⠦ ⠧ ⠇ ⠏)
  local i=0 started=$SECONDS pid elapsed
  SPIN_TMP=$(mktemp)
  "$@" > "$SPIN_TMP" 2>&1 &
  pid=$!
  mute_keys
  hide_cursor
  while kill -0 "$pid" 2>/dev/null; do
    elapsed=""
    if (( SECONDS - started >= 3 )); then elapsed=" $(( SECONDS - started ))s"; fi
    printf '\r\033[K  %s%s%s %s%s%s' "$C_ACCENT" "${frames[i % 10]}" "$C_RESET" "$label" "$C_DIM" "$elapsed$C_RESET"
    i=$((i + 1))
    sleep 0.08
  done
  wait "$pid" || status=$?
  printf '\r\033[K'
  show_cursor
  unmute_keys
  RUN_OUT=$(cat "$SPIN_TMP")
  rm -f "$SPIN_TMP"
  SPIN_TMP=""
  return $status
}

# Redraws a one-line progress bar: $1 done of $2, working on $3.
progress() {
  local width=24 filled=$(( $1 * 24 / $2 )) full="" empty="" i
  for (( i = 0; i < width; i++ )); do
    if (( i < filled )); then full+="█"; else empty+="░"; fi
  done
  printf '\r\033[K  %s%s%s%s%s  %s/%s  %s' "$C_ACCENT" "$full" "$C_DIM" "$empty" "$C_RESET" "$1" "$2" "$3"
}

# Reads one keypress from the terminal into KEY: up, down, pgup, pgdn, home,
# end, enter, space, esc, or the character itself.
read_key() {
  local k="" rest=""
  if ! IFS= read -rsn1 k <&3; then KEY=esc; return 0; fi
  case "$k" in
    $'\033')
      # An arrow key is ESC plus two more bytes. A lone ESC has nothing behind
      # it, hence the timeout (whole seconds: bash 3.2 takes no fractions).
      IFS= read -rsn2 -t 1 rest <&3 || rest=""
      case "$rest" in
        '[A'|'OA') KEY=up ;;
        '[B'|'OB') KEY=down ;;
        '[H'|'OH') KEY=home ;;
        '[F'|'OF') KEY=end ;;
        '[5') IFS= read -rsn1 -t 1 rest <&3 || true; KEY=pgup ;;
        '[6') IFS= read -rsn1 -t 1 rest <&3 || true; KEY=pgdn ;;
        *) KEY=esc ;;
      esac ;;
    "") KEY=enter ;;
    " ") KEY=space ;;
    *) KEY="$k" ;;
  esac
}

# Erases the $1 lines just drawn and leaves, for a menu the user backed out of.
cancel_menu() {
  printf '\033[%dA\033[J' "$1"
  show_cursor
  echo "  ${C_DIM}Cancelled. Nothing was changed.${C_RESET}"
  exit 0
}

# Arrow-key single choice. $1 is the question, the rest are "label|hint" items.
# Sets MENU_INDEX to the chosen item; exits if the user backs out.
menu_select() {
  local question="$1"; shift
  local n=$# cur=0 i item width=0 room
  local -a labels=() hints=()
  term_size
  for item in "$@"; do
    item="${item%%|*}"
    if (( ${#item} > width )); then width=${#item}; fi
  done
  room=$(( TERM_COLS - width - 8 ))
  for item in "$@"; do
    labels+=("$(pad "${item%%|*}" "$width")")
    if (( room < 12 )); then hints+=(""); else hints+=("$(fit "${item#*|}" "$room")"); fi
  done

  hide_cursor
  echo "  ${C_ACCENT}?${C_RESET} ${C_BOLD}$question${C_RESET}  ${C_DIM}↑↓ move · enter select · q quit${C_RESET}"
  while true; do
    for (( i = 0; i < n; i++ )); do
      if (( i == cur )); then
        printf '\033[K  %s❯ %s%s%s  %s%s%s\n' "$C_ACCENT" "$C_BOLD" "${labels[i]}" "$C_RESET" "$C_DIM" "${hints[i]}" "$C_RESET"
      else
        printf '\033[K    %s  %s%s%s\n' "${labels[i]}" "$C_DIM" "${hints[i]}" "$C_RESET"
      fi
    done
    read_key
    case "$KEY" in
      up|k) cur=$(( (cur + n - 1) % n )) ;;
      down|j) cur=$(( (cur + 1) % n )) ;;
      home) cur=0 ;;
      end) cur=$(( n - 1 )) ;;
      enter|space) break ;;
      q|esc) cancel_menu $(( n + 1 )) ;;
      [1-9]) if (( KEY <= n )); then cur=$(( KEY - 1 )); break; fi ;;
    esac
    printf '\033[%dA' "$n"
  done

  printf '\033[%dA\033[J' $(( n + 1 ))
  show_cursor
  item="${labels[cur]}"
  ok "$question ${C_DIM}·${C_RESET} ${C_ACCENT}${item%"${item##*[! ]}"}${C_RESET}"
  MENU_INDEX=$cur
  SECONDS=0
}

# Arrow-key checklist. $1 is the question, the rest are "label|hint" items.
# Sets PICKED to the chosen indices, space-separated; exits if the user backs out.
multi_select() {
  local question="$1"; shift
  local n=$# cur=0 top=0 count=0 i item width=0 room rows note="" more below keys
  local -a labels=() hints=() on=()
  term_size
  for item in "$@"; do
    item="${item%%|*}"
    if (( ${#item} > width )); then width=${#item}; fi
  done
  room=$(( TERM_COLS - width - 10 ))
  for item in "$@"; do
    labels+=("$(pad "${item%%|*}" "$width")")
    if (( room < 12 )); then hints+=(""); else hints+=("$(fit "${item#*|}" "$room")"); fi
    on+=(0)
  done
  rows=$(( TERM_ROWS - 6 ))
  if (( rows > 16 )); then rows=16; fi
  if (( rows < 4 )); then rows=4; fi
  if (( rows > n )); then rows=$n; fi
  keys="space toggle · a all · enter confirm · q quit"
  if (( TERM_COLS < 96 )); then keys="space · a all · enter · q quit"; fi

  hide_cursor
  echo "  ${C_ACCENT}?${C_RESET} ${C_BOLD}$question${C_RESET}"
  while true; do
    if (( cur < top )); then top=$cur; fi
    if (( cur >= top + rows )); then top=$(( cur - rows + 1 )); fi
    for (( i = top; i < top + rows; i++ )); do
      local box="${C_DIM}◯${C_RESET}" pointer=" " weight=""
      if (( on[i] == 1 )); then box="${C_ACCENT}◉${C_RESET}"; fi
      if (( i == cur )); then pointer="${C_ACCENT}❯${C_RESET}"; weight="$C_BOLD"; fi
      printf '\033[K  %s %s %s%s%s  %s%s%s\n' "$pointer" "$box" "$weight" "${labels[i]}" "$C_RESET" "$C_DIM" "${hints[i]}" "$C_RESET"
    done
    more=""
    below=$(( n - top - rows ))
    if (( top > 0 )); then more+=" · ↑ $top more"; fi
    if (( below > 0 )); then more+=" · ↓ $below more"; fi
    if [[ -n "$note" ]]; then
      printf '\033[K  %s%s%s\n' "$C_YELLOW" "$note" "$C_RESET"
    else
      printf '\033[K  %s%s selected · %s%s%s\n' "$C_DIM" "$count" "$keys" "$more" "$C_RESET"
    fi

    read_key
    note=""
    case "$KEY" in
      up|k) cur=$(( (cur + n - 1) % n )) ;;
      down|j) cur=$(( (cur + 1) % n )) ;;
      pgup) cur=$(( cur - rows > 0 ? cur - rows : 0 )) ;;
      pgdn) cur=$(( cur + rows < n ? cur + rows : n - 1 )) ;;
      home|g) cur=0 ;;
      end|G) cur=$(( n - 1 )) ;;
      space)
        if (( on[cur] == 1 )); then on[cur]=0; count=$(( count - 1 )); else on[cur]=1; count=$(( count + 1 )); fi ;;
      a)
        local value=1
        if (( count == n )); then value=0; fi
        for (( i = 0; i < n; i++ )); do on[i]=$value; done
        count=$(( value * n )) ;;
      enter)
        if (( count > 0 )); then break; fi
        note="Nothing selected yet: press space on a row, or a for all." ;;
      q|esc) cancel_menu $(( rows + 2 )) ;;
    esac
    printf '\033[%dA' $(( rows + 1 ))
  done

  printf '\033[%dA\033[J' $(( rows + 2 ))
  show_cursor
  PICKED=""
  for (( i = 0; i < n; i++ )); do
    if (( on[i] == 1 )); then PICKED+="$i "; fi
  done
  ok "$question ${C_DIM}·${C_RESET} ${C_ACCENT}$count selected${C_RESET}"
  SECONDS=0
}

usage() {
  banner
  local b="$C_BOLD" a="$C_ACCENT" d="$C_DIM" r="$C_RESET" entry
  echo "${b}Usage:${r} install.sh [update] [OPTIONS]"
  echo ""
  echo "Install agent skills to your Cursor or Claude Code skills directory."
  echo "Run it with no options for an interactive menu."
  echo ""
  echo "${b}Commands:${r}"
  printf '  %s%-26s%s %s\n' "$a" "update" "$r" "Pull this repo, update the vendor packs, and re-link every"
  printf '  %-26s %s\n' "" "skill into ~/.cursor and ~/.claude. After --self has run once"
  printf '  %-26s %s\n' "" "this works from any folder as: skills update"
  echo ""
  echo "${b}Options:${r}"
  while IFS='|' read -r flag text; do
    printf '  %s%-26s%s %s\n' "$a" "$flag" "$r" "$text"
  done <<'EOF'
--all|Install all skills (non-interactive)
--skill <name>|Install a single skill by name
--target <dir>|Override the install directory
--force|Overwrite existing skills without confirming
--symlink|Symlink skills into the target instead of copying
|(live edits)
--self|Wire this repo into your own ~/.cursor and ~/.claude
|(edit-once symlinks)
--check|Validate frontmatter, SKILLS-array sync, the
|README/index.html catalogs, and the no-em-dash rule,
|then exit
--update-vendor [name...]|Update vendor submodules to their latest upstream
|(all, or only the named ones), re-link their skills,
|and publish the result as a merged pull request
--no-pr|With update or --update-vendor: keep the vendor update
|local instead of opening a pull request
-h, --help|Show this help message
EOF
  echo ""
  # On a terminal, cut descriptions so each skill stays on one line.
  local text room=0
  if [[ "$INTERACTIVE" = true ]]; then
    term_size
    room=$(( TERM_COLS - 34 ))
  fi
  echo "${b}Available skills:${r}"
  for entry in "${SKILLS[@]}"; do
    text="${entry#*:}"
    if (( room >= 20 )); then text=$(fit "$text" "$room"); fi
    printf '  %s%-30s%s %s%s%s\n' "$a" "${entry%%:*}" "$r" "$d" "$text" "$r"
  done
  echo ""
  echo "${b}Vendor skills (via git submodules):${r}"
  for entry in "${VENDOR_SKILLS[@]}"; do
    local rest="${entry#*:}"
    printf '  %s%-30s%s %s%s%s\n' "$a" "${entry%%:*}" "$r" "$d" "https://github.com/${rest%%:*}" "$r"
  done
}

detect_platforms() {
  local platforms=()
  if [[ -d "$HOME/.cursor" ]]; then
    platforms+=("cursor:$HOME/.cursor/skills")
  fi
  if [[ -d "$HOME/.claude" ]]; then
    platforms+=("claude:$HOME/.claude/skills")
  fi
  echo "${platforms[@]:-}"
}

confirm_overwrite() {
  local answer
  printf "  Skill already exists at %s. Overwrite? [y/N] " "$1"
  read -r answer
  [[ "$answer" =~ ^[Yy]$ ]]
}

# Sets SOURCE_DIR to the skills directory. When run outside the repo, clones it
# to a temp dir that the EXIT trap removes.
resolve_source_dir() {
  if [[ -d "$SCRIPT_DIR/skills" ]]; then
    SOURCE_DIR="$SCRIPT_DIR/skills"
    return
  fi

  if ! command -v git &>/dev/null; then
    echo "Error: git is required to download skills remotely." >&2
    exit 1
  fi

  CLEANUP_TMP="$(mktemp -d)"
  if [[ "$IS_TTY" = false ]]; then echo "Downloading skills from $REPO_URL..." >&2; fi
  if ! spin "Downloading skills from ${REPO_URL#https://}" git clone --depth 1 --quiet "$REPO_URL" "$CLEANUP_TMP/repo"; then
    echo "Error: could not download $REPO_URL" >&2
    printf '%s\n' "$RUN_OUT" | tail -3 | sed 's/^/  /' >&2
    exit 1
  fi
  if [[ "$IS_TTY" = true ]]; then ok "Downloaded the latest skills"; fi
  SOURCE_DIR="$CLEANUP_TMP/repo/skills"
}

# Checks every vendor submodule out at the commit the repo pins. That discards
# an update whose pointer was never staged, so say so instead of doing it quietly.
init_vendor_submodules() {
  [[ -f "$SCRIPT_DIR/.gitmodules" ]] || return 0
  if [[ "$IS_TTY" = false ]]; then echo "Initializing vendor submodules..."; fi

  local line sha path pinned
  while IFS= read -r line; do
    [[ "$line" == +* ]] || continue
    read -r sha path _ <<< "${line#+}"
    pinned=$(git -C "$SCRIPT_DIR" ls-files -s -- "$path" | awk '{print $2}')
    echo "  ${C_YELLOW}!${C_RESET} $path: checked out at ${sha:0:7}, syncing to the pinned ${pinned:0:7}"
  done < <(git -C "$SCRIPT_DIR" submodule status 2>/dev/null || true)

  if ! spin "Syncing vendor skills" git -C "$SCRIPT_DIR" submodule update --init --recursive --quiet; then
    warn "Could not initialize vendor submodules:"
    printf '%s\n' "$RUN_OUT" | tail -3 | sed 's/^/    /' >&2
  fi
}

# Version a vendor declares: plugin.json first, then the `version:` frontmatter
# of one of its skills. Prints nothing when it declares none.
vendor_version() {
  local root="$SCRIPT_DIR/vendor/$1" skills_subdir="$2" version="" f
  for f in "$root/.claude-plugin/plugin.json" "$root/plugin.json"; do
    [[ -f "$f" ]] || continue
    version=$(grep -o '"version": *"[^"]*"' "$f" | head -1 | sed 's/.*"\([^"]*\)"$/\1/' || true)
    [[ -z "$version" ]] || break
  done
  if [[ -z "$version" ]]; then
    for f in "$root/$skills_subdir"/SKILL.md "$root/$skills_subdir"/*/SKILL.md; do
      [[ -f "$f" ]] || continue
      version=$(awk '/^---/ { n++; next }
        n == 1 && /^[[:space:]]*version:/ { sub(/^[[:space:]]*version:[[:space:]]*/, ""); print; exit }
        n >= 2 { exit }' "$f" | tr -d '"'\'' \r')
      [[ -z "$version" ]] || break
    done
  fi
  echo "$version"
}

# "v1.2.3", or "main" for a vendor that declares no version.
version_label() {
  if [[ -n "$1" ]]; then echo "v$1"; else echo "main"; fi
}

# Names of the skills a vendor ships, one per line.
vendor_skill_names() {
  local base="$SCRIPT_DIR/vendor/$1/$2" d
  [[ "$2" != "." ]] || return 0
  for d in "$base"/*/; do
    [[ ! -f "$d/SKILL.md" ]] || basename "$d"
  done
}

# Symlinks in $2 that point into vendor $1 but whose target no longer exists.
dangling_vendor_links() {
  local link target
  for link in "$2"/*; do
    [[ -L "$link" && ! -e "$link" ]] || continue
    target=$(readlink "$link")
    [[ "$target" == "../vendor/$1" || "$target" == "../vendor/$1/"* ]] || continue
    basename "$link"
  done
}

# Joins the lines of $1 into "a, b, c".
join_lines() {
  local line joined=""
  while IFS= read -r line; do
    [[ -z "$line" ]] || joined+="${joined:+, }$line"
  done <<< "$1"
  echo "$joined"
}

# Lines of $1 that are not lines of $2.
lines_not_in() {
  local line
  while IFS= read -r line; do
    [[ -n "$line" ]] || continue
    grep -qxF -- "$line" <<< "$2" || echo "$line"
  done <<< "$1"
}

# The "Version" cell of a vendor's row in the README "Vendor skills" table.
readme_vendor_version() {
  awk -F'|' -v link="](https://github.com/$1)" '
    /^## Vendor skills/ { on = 1 }
    on && index($3, link) { gsub(/^ +| +$/, "", $4); print $4; exit }
  ' "$SCRIPT_DIR/README.md"
}

# Links one vendor's skills into $2. Sets LINK_NEW (links that were missing or
# pointed elsewhere) and LINK_MISSING (pinned skills the vendor no longer
# ships), one name per line. Prints nothing: callers report.
link_one_vendor() {
  local entry="$1" skills_dir="$2"
  LINK_NEW=""
  LINK_MISSING=""

  # Format: name:owner/repo:skills_subdir[:skill1,skill2,...]
  # The optional 4th field pins which skills to link; omit it to link them all.
  # A skills_subdir of "." means the repo root is itself one skill, linked as $vendor_name.
  local vendor_name repo skills_subdir skills_filter
  IFS=':' read -r vendor_name repo skills_subdir skills_filter <<< "$entry"
  local vendor_skills_path="$SCRIPT_DIR/vendor/$vendor_name/$skills_subdir"

  if [[ ! -d "$vendor_skills_path" ]]; then
    warn "vendor skills not found at $vendor_skills_path (run git submodule update)"
    return 0
  fi

  local skill_dirs=()
  if [[ "$skills_subdir" == "." ]]; then
    skill_dirs=("$vendor_skills_path/")
  elif [[ -n "${skills_filter:-}" ]]; then
    local wanted name
    IFS=',' read -ra wanted <<< "$skills_filter"
    for name in "${wanted[@]}"; do
      skill_dirs+=("$vendor_skills_path/$name/")
    done
  else
    skill_dirs=("$vendor_skills_path"/*/)
  fi

  local skill_dir
  for skill_dir in "${skill_dirs[@]}"; do
    local skill_name rel_target
    if [[ "$skills_subdir" == "." ]]; then
      skill_name="$vendor_name"
      rel_target="../vendor/$vendor_name"
    else
      skill_name=$(basename "$skill_dir")
      rel_target="../vendor/$vendor_name/$skills_subdir/$skill_name"
    fi
    local link_path="$skills_dir/$skill_name"

    if [[ ! -d "$skill_dir" ]]; then
      # An unmatched glob is not a skill; a pinned name with no directory is.
      [[ -n "${skills_filter:-}" ]] || continue
      LINK_MISSING+="$skill_name"$'\n'
      continue
    fi

    # An own skill of the same name takes priority over the vendor's.
    if [[ -e "$link_path" ]] && [[ ! -L "$link_path" ]]; then
      continue
    fi

    if [[ "$(readlink "$link_path" 2>/dev/null || true)" != "$rel_target" ]]; then
      LINK_NEW+="$skill_name"$'\n'
    fi

    # -n (no-dereference): without it, re-running over an existing symlink that
    # points at a directory makes ln create the link *inside* that directory,
    # producing nested self-symlinks inside the submodules.
    ln -sfn "$rel_target" "$link_path"
  done
}

# Links every vendor's skills into $1 and prints one summary line.
link_vendor_skills() {
  local entry skill link count=0
  for entry in "${VENDOR_SKILLS[@]}"; do
    link_one_vendor "$entry" "$1"
    while IFS= read -r skill; do
      [[ -n "$skill" ]] || continue
      warn "$skill is pinned in VENDOR_SKILLS but ${entry%%:*} no longer ships it"
    done <<< "$LINK_MISSING"
  done
  for link in "$1"/*; do
    if [[ -L "$link" ]]; then count=$((count + 1)); fi
  done
  ok "$count vendor skills in sync"
}

# A note under a vendor's row in the update report: $1 glyph, $2 label, $3 skill
# names (one per line), wrapped so a long list does not run off the edge.
vendor_note() {
  local line first=true
  while IFS= read -r line; do
    if [[ "$first" = true ]]; then echo "      $1 $line"; else echo "          $line"; fi
    first=false
  done < <(printf '%s %s\n' "$2" "$(join_lines "$3")" | fold -s -w $(( TERM_COLS > 54 ? TERM_COLS - 14 : 66 )))
}

# Stops with an error unless this script sits in a git clone of the repo.
require_clone() {
  if [[ ! -f "$SCRIPT_DIR/.gitmodules" ]] || ! git -C "$SCRIPT_DIR" rev-parse --git-dir &>/dev/null; then
    echo "Error: $1 only works inside a git clone of $REPO_URL." >&2
    exit 1
  fi
}

# Width of the vendor-name column, so every vendor table lines up.
vendor_name_width() {
  local entry name width=0
  for entry in "${VENDOR_SKILLS[@]}"; do
    name="${entry%%:*}"
    if (( ${#name} > width )); then width=${#name}; fi
  done
  echo "$width"
}

# Moves each vendor (all, or those in VENDOR_ONLY) to its latest upstream
# commit, re-links its skills and stages the new pointer. Prints one row per
# vendor and counts the ones that failed in VENDOR_FAILED.
fetch_vendors() {

  local -a entries=()
  local entry name found
  if [[ ${#VENDOR_ONLY[@]} -eq 0 ]]; then
    entries=("${VENDOR_SKILLS[@]}")
  else
    for name in "${VENDOR_ONLY[@]}"; do
      found=""
      for entry in "${VENDOR_SKILLS[@]}"; do
        [[ "${entry%%:*}" != "$name" ]] || found="$entry"
      done
      if [[ -z "$found" ]]; then
        echo "Error: unknown vendor '$name'. Known vendors:" >&2
        for entry in "${VENDOR_SKILLS[@]}"; do echo "  ${entry%%:*}" >&2; done
        return 1
      fi
      entries+=("$found")
    done
  fi

  local name_width
  name_width=$(vendor_name_width)

  local noun="vendors"
  [[ ${#entries[@]} -ne 1 ]] || noun="vendor"
  term_size
  banner "Updating ${#entries[@]} $noun"
  if [[ "$IS_TTY" = false ]]; then
    echo "Updating ${#entries[@]} $noun from upstream"
    echo ""
  fi

  local updated=0 failed=0
  for entry in "${entries[@]}"; do
    local vendor_name repo skills_subdir skills_filter
    IFS=':' read -r vendor_name repo skills_subdir skills_filter <<< "$entry"
    local path="vendor/$vendor_name" dir="$SCRIPT_DIR/vendor/$vendor_name"
    local padded_name
    padded_name=$(pad "$vendor_name" "$name_width")

    # An uninitialized submodule is an empty directory, where git would answer
    # for the parent repo instead.
    local old_sha="" old_version="" old_skills=""
    if [[ -e "$dir/.git" ]]; then
      old_sha=$(git -C "$dir" rev-parse HEAD)
      old_version=$(vendor_version "$vendor_name" "$skills_subdir")
      old_skills=$(vendor_skill_names "$vendor_name" "$skills_subdir")
    fi

    local status=0
    spin "$padded_name  fetching" \
      git -C "$SCRIPT_DIR" submodule update --init --remote --merge -- "$path" || status=$?

    if [[ $status -ne 0 ]]; then
      echo "  ${C_RED}✗ $padded_name  update failed${C_RESET}"
      printf '%s\n' "$RUN_OUT" | grep -v '^[[:space:]]*$' | tail -3 | sed 's/^/      /'
      failed=$((failed + 1))
      continue
    fi

    local new_sha new_version versions
    new_sha=$(git -C "$dir" rev-parse HEAD)
    new_version=$(vendor_version "$vendor_name" "$skills_subdir")
    versions=$(version_label "$new_version")
    if [[ -n "$old_sha" && "$old_version" != "$new_version" ]]; then
      versions="$(version_label "$old_version") → $versions"
    fi
    versions=$(pad "$versions" 20)

    if [[ "$old_sha" == "$new_sha" ]]; then
      echo "  ${C_DIM}✓ $padded_name  $versions  up to date${C_RESET}"
    else
      local change="cloned"
      if [[ -n "$old_sha" ]]; then
        change="$(git -C "$dir" rev-list --count "$old_sha..$new_sha") commits"
        [[ "$change" != "1 commits" ]] || change="1 commit"
      fi
      echo "  ${C_GREEN}↑${C_RESET} ${C_BOLD}$padded_name${C_RESET}  $versions  ${C_GREEN}$change${C_RESET}"
      updated=$((updated + 1))
    fi

    # Staged right away: every other install.sh run checks submodules out at
    # the staged pointer, which would silently undo this update.
    git -C "$SCRIPT_DIR" add -- "$path"

    link_one_vendor "$entry" "$SCRIPT_DIR/skills"

    # New upstream skills that were not linked: the vendor is pinned to a subset.
    local skill unlinked="" dangling
    if [[ -n "$old_sha" ]]; then
      while IFS= read -r skill; do
        [[ -z "$skill" || -e "$SCRIPT_DIR/skills/$skill" ]] || unlinked+="$skill"$'\n'
      done <<< "$(lines_not_in "$(vendor_skill_names "$vendor_name" "$skills_subdir")" "$old_skills")"
    fi
    dangling=$(dangling_vendor_links "$vendor_name" "$SCRIPT_DIR/skills")
    if [[ -n "$LINK_NEW" ]]; then
      vendor_note "${C_YELLOW}+${C_RESET}" "linked, not in the catalogs yet:" "$LINK_NEW"
    fi
    if [[ -n "$unlinked" ]]; then
      vendor_note "${C_DIM}+${C_RESET}" "new upstream, not linked:" "$unlinked"
    fi
    if [[ -n "$dangling" ]]; then
      vendor_note "${C_RED}✗${C_RESET}" "dangling symlink, removed or renamed upstream:" "$dangling"
    fi
  done

  echo ""
  local summary="$updated updated, $(( ${#entries[@]} - updated - failed )) up to date"
  [[ $failed -eq 0 ]] || summary+=", ${C_RED}$failed failed${C_RESET}"
  echo "  $summary"
  VENDOR_FAILED=$failed
}

# Copies stdin to the system clipboard. Fails when there is no tool for it.
copy_to_clipboard() {
  if command -v pbcopy &>/dev/null; then pbcopy
  elif command -v wl-copy &>/dev/null; then wl-copy
  elif command -v xclip &>/dev/null; then xclip -selection clipboard
  else return 1
  fi
}

# A vendor's version as the README vendor table writes it: "v1.2.3 (2026-01-02)"
# from the version it declares, else its last tag (with a plus when the
# checkout is past it), else "main".
vendor_label() {
  local dir="$SCRIPT_DIR/vendor/$1" version tag when
  version=$(vendor_version "$1" "$2")
  when=$(git -C "$dir" log -1 --date=short --format=%cd)
  tag=$(git -C "$dir" describe --tags --abbrev=0 2>/dev/null || true)
  if [[ -n "$version" ]]; then
    echo "v$version ($when)"
  elif [[ -z "$tag" ]]; then
    echo "main ($when)"
  elif git -C "$dir" describe --tags --exact-match &>/dev/null; then
    echo "$tag ($when)"
  else
    echo "$tag+ main ($when)"
  fi
}

# Brings README.md and index.html in line with a vendor's checked-out version:
# its row in the README vendor table (the version, and the "also ships" list
# where the row has one) and the version quoted next to its repo link elsewhere.
sync_vendor_docs() {
  local vendor_name="$1" repo="$2" skills_subdir="$3" label="$4"
  local readme="$SCRIPT_DIR/README.md" old new extras="" skill file tmp
  old=$(readme_vendor_version "$repo")
  old="${old%% *}"; old="${old%+}"
  new="${label%% *}"; new="${new%+}"

  while IFS= read -r skill; do
    [[ -z "$skill" || -e "$SCRIPT_DIR/skills/$skill" ]] || extras+="${extras:+, }\`$skill\`"
  done <<< "$(vendor_skill_names "$vendor_name" "$skills_subdir")"

  tmp=$(mktemp)
  awk -F'|' -v OFS='|' -v link="](https://github.com/$repo)" -v label="$label" -v extras="$extras" '
    /^## Vendor skills/ { table = 1 }
    table && index($3, link) {
      $4 = " " label " "
      if (extras != "" && match($0, /also ships `[^;]*; add any/)) {
        $0 = substr($0, 1, RSTART - 1) "also ships " extras "; add any" substr($0, RSTART + RLENGTH)
      }
    }
    { print }
  ' "$readme" > "$tmp" && cat "$tmp" > "$readme"

  # "v1.0.2" must not match inside "v1.0.20", so a digit right after is no match.
  if [[ "$old" != "$new" && "$old" == v[0-9]* && "$new" == v[0-9]* ]]; then
    for file in "$readme" "$SCRIPT_DIR/index.html"; do
      awk -v slug="github.com/$repo" -v old="$old" -v new="$new" '
        index($0, slug) {
          out = ""; rest = $0
          while ((i = index(rest, old)) > 0) {
            after = substr(rest, i + length(old), 1)
            out = out substr(rest, 1, i - 1) (after ~ /[0-9]/ ? old : new)
            rest = substr(rest, i + length(old))
          }
          $0 = out rest
        }
        { print }
      ' "$file" > "$tmp" && cat "$tmp" > "$file"
    done
  fi
  rm -f "$tmp"
}

# Name of the branch pull requests are opened against.
default_branch() {
  local ref
  ref=$(git -C "$SCRIPT_DIR" symbolic-ref --quiet --short refs/remotes/origin/HEAD 2>/dev/null || true)
  if [[ -n "$ref" ]]; then
    echo "${ref#origin/}"
  elif git -C "$SCRIPT_DIR" show-ref --verify --quiet refs/remotes/origin/main; then
    echo main
  else
    echo master
  fi
}

# https://github.com/owner/repo for this clone's origin, whatever form its URL takes.
origin_url() {
  local url
  url=$(git -C "$SCRIPT_DIR" remote get-url origin 2>/dev/null || echo "$REPO_URL")
  url="${url%.git}"
  case "$url" in
    ssh://git@*) url="https://${url#ssh://git@}" ;;
    git@*:*) url="${url#git@}"; url="https://${url%%:*}/${url#*:}" ;;
  esac
  echo "$url"
}

repo_gh() { (cd "$SCRIPT_DIR" && gh "$@"); }

# One red line plus the last lines of whatever the failed command printed.
report_failure() {
  echo "  ${C_RED}✗ $1${C_RESET}"
  printf '%s\n' "$RUN_OUT" | grep -v '^[[:space:]]*$' | tail -3 | sed 's/^/      /'
}

# Commits the staged vendor update on its own branch, opens a pull request,
# waits for CI, squash-merges it and pulls the result. $1 commit message and
# pull request title, $2 pull request body, $3 base branch. Returns non-zero,
# having said why and where things stand, whenever it stops short of a merge.
publish_vendor_update() {
  local message="$1" body="$2" base="$3" branch compare url status tries=0
  local -a g=(git -C "$SCRIPT_DIR")
  "${g[@]}" add -- README.md index.html
  branch="vendor-update-$("${g[@]}" write-tree | cut -c1-10)"
  compare="$(origin_url)/compare/$base...$branch?expand=1"

  # The branch name comes from the content, so the same update is never pushed twice.
  if "${g[@]}" ls-remote --exit-code --heads origin "$branch" &>/dev/null; then
    warn "This update is already pushed as $branch. Finish its pull request:"
    echo "      $compare"
    return 1
  fi

  if ! RUN_OUT=$("${g[@]}" checkout -q -B "$branch" 2>&1 && "${g[@]}" commit -q -m "$message" 2>&1); then
    report_failure "Could not commit the vendor update"
    "${g[@]}" checkout -q "$base" 2>/dev/null || true
    return 1
  fi
  if ! spin "Pushing $branch" "${g[@]}" push --quiet -u origin "$branch"; then
    report_failure "Could not push $branch"
    # Back to the base branch with the update staged again, as it was.
    if "${g[@]}" checkout -q "$base"; then "${g[@]}" cherry-pick -n "$branch" &>/dev/null || true; fi
    "${g[@]}" branch -q -D "$branch" &>/dev/null || true
    return 1
  fi
  "${g[@]}" checkout -q "$base"

  if ! command -v gh &>/dev/null; then
    ok "Pushed $branch"
    warn "The GitHub CLI (gh) is not installed, so open the pull request yourself:"
    echo "      $compare"
    return 1
  fi
  if ! spin "Opening the pull request" repo_gh pr create --base "$base" --head "$branch" --title "$message" --body "$body"; then
    report_failure "Could not open the pull request"
    echo "      The branch is pushed, so open it yourself: $compare"
    return 1
  fi
  url=$(printf '%s\n' "$RUN_OUT" | grep -o 'https://[^ ]*/pull/[0-9]*' | tail -1 || true)
  ok "Pull request  ${url:-opened}"

  # CI takes a moment to register on a new pull request, and until it does gh
  # says there are no checks.
  while true; do
    status=0
    spin "Waiting for CI" repo_gh pr checks "$branch" --watch --interval 5 || status=$?
    [[ $status -ne 0 ]] || break
    if [[ "$RUN_OUT" != *"no checks reported"* ]]; then
      report_failure "CI did not pass, so the pull request is left open: $url"
      return 1
    fi
    if (( tries >= 8 )); then
      warn "No CI checks showed up, so the pull request is left open: $url"
      return 1
    fi
    tries=$((tries + 1))
    sleep 4
  done

  if ! spin "Merging" repo_gh pr merge "$branch" --squash --delete-branch; then
    report_failure "Could not merge the pull request: $url"
    return 1
  fi
  spin "Pulling the merge" "${g[@]}" pull --ff-only --quiet || report_failure "Merged, but could not pull it back"
  "${g[@]}" branch -q -D "$branch" &>/dev/null || true
  ok "Merged into $base"
}

# Finishes a vendor update for every staged vendor pointer. It writes the new
# versions into README.md and index.html, then publishes the update as a
# merged pull request. When that needs a person (new skills to catalog, a
# dangling link, unrelated local changes) or --no-pr was passed, it prints a
# prompt for a coding agent instead and sets VENDOR_PENDING. It reads the index
# rather than this run, so a later run picks up what an earlier one left.
vendor_next_steps() {
  local entry staged
  staged=$(git -C "$SCRIPT_DIR" diff --cached --name-only -- vendor)

  local -a pending=()
  local versions="" dangling="" label=""
  for entry in "${VENDOR_SKILLS[@]}"; do
    local vendor_name repo skills_subdir skills_filter
    IFS=':' read -r vendor_name repo skills_subdir skills_filter <<< "$entry"
    grep -qxF -- "vendor/$vendor_name" <<< "$staged" || continue
    pending+=("$vendor_name")
    label=$(vendor_label "$vendor_name" "$skills_subdir")
    versions+="- $vendor_name: $label"$'\n'
    sync_vendor_docs "$vendor_name" "$repo" "$skills_subdir" "$label"
    dangling+=$(dangling_vendor_links "$vendor_name" "$SCRIPT_DIR/skills")$'\n'
  done

  [[ ${#pending[@]} -gt 0 ]] || return 0
  git -C "$SCRIPT_DIR" add -- README.md index.html

  local message joined
  printf -v joined '%s, ' "${pending[@]}"
  message="update vendor skills: ${joined%, }"
  if [[ ${#pending[@]} -eq 1 ]]; then
    label="${label%% *}"
    [[ "$label" != main ]] || label=$(git -C "$SCRIPT_DIR/vendor/${pending[0]}" rev-parse --short HEAD)
    message="update ${pending[0]} to $label"
  fi
  dangling=$(join_lines "$dangling")

  # Anything a person has to look at first keeps the update local.
  local base branch why=""
  base=$(default_branch)
  branch=$(git -C "$SCRIPT_DIR" symbolic-ref --quiet --short HEAD 2>/dev/null || echo "a detached HEAD")
  if [[ "$NO_PR" = true ]]; then
    why="--no-pr was passed"
  elif [[ -n "$dangling" ]]; then
    why="a linked skill was removed or renamed upstream"
  elif ! check_skills > /dev/null; then
    why="the catalogs are out of sync"
  elif [[ "$branch" != "$base" ]]; then
    why="this clone is on $branch, not $base"
  elif git -C "$SCRIPT_DIR" status --porcelain --untracked-files=no -- . ':!vendor' ':!README.md' ':!index.html' | grep -q .; then
    why="there are other uncommitted changes in this clone"
  elif git -C "$SCRIPT_DIR" status --porcelain -- skills | grep -q '^??'; then
    why="skills/ has entries that are not committed yet"
  fi

  if [[ -z "$why" ]]; then
    echo ""
    if publish_vendor_update "$message" "Vendor packs moved to their latest upstream by \`install.sh\`:"$'\n\n'"$versions" "$base"; then
      return 0
    fi
    VENDOR_PENDING=true
    return 0
  fi
  VENDOR_PENDING=true

  local step=1 prompt
  prompt="Finish the vendor skills update in this repo. The new vendor pointers and the versions in README.md and index.html are already staged. Follow \"Updating vendor skills\" in AGENTS.md, and do not edit anything under vendor/."$'\n\n'
  if [[ -n "$dangling" ]]; then
    prompt+="$step. These symlinks in skills/ are dangling because upstream removed or renamed the skill: $dangling. Re-point or delete each one, then update VENDOR_SKILLS in install.sh and both catalogs to match."$'\n'
    step=$((step + 1))
  fi
  prompt+="$step. Run ./install.sh --check and fix everything it reports. A newly linked skill needs a README.md catalog row and an index.html card (take the description from its SKILL.md), and both skill counts must match."$'\n'
  step=$((step + 1))
  prompt+="$step. Commit skills/, README.md, index.html and install.sh with the message \"$message\"."

  local how="paste this into your coding agent" rule="────────────────────────────────────────────────────────────"
  if [[ "$IS_TTY" = true ]] && printf '%s\n' "$prompt" | copy_to_clipboard 2>/dev/null; then
    how="copied to your clipboard, paste it into your coding agent"
  fi
  echo ""
  echo "  ${C_YELLOW}!${C_RESET} Not published as a pull request: $why."
  echo "  ${C_BOLD}Next${C_RESET} ${C_DIM}· $how${C_RESET}"
  echo "  ${C_DIM}$rule${C_RESET}"
  printf '%s\n' "$prompt" | fold -s -w $(( TERM_COLS > 44 ? TERM_COLS - 4 : 76 )) | sed 's/^/  /;s/ *$//'
  echo "  ${C_DIM}$rule${C_RESET}"
}

update_vendor() {
  require_clone --update-vendor
  fetch_vendors
  vendor_next_steps
  [[ $VENDOR_FAILED -eq 0 ]]
}

in_array() {
  local needle="$1"; shift
  local item
  for item in "$@"; do
    [[ "$item" == "$needle" ]] && return 0
  done
  return 1
}

# Validate every own skill (directory with a SKILL.md), that the SKILLS array
# stays in sync with the directories on disk, that README.md and index.html
# catalog every skill (own and vendor), and that own prose has no em dash.
# Returns non-zero on any problem so it can gate CI.
check_skills() {
  local src="$SCRIPT_DIR/skills"
  local errors=0
  local -a dir_skills=()
  local -a arr_skills=()

  local entry
  for entry in "${SKILLS[@]}"; do
    arr_skills+=("${entry%%:*}")
  done

  local dir skill_name md decl_name
  for dir in "$src"/*/; do
    [[ -L "${dir%/}" ]] && continue   # vendor symlinks are validated upstream
    skill_name="$(basename "$dir")"
    dir_skills+=("$skill_name")
    md="$dir/SKILL.md"

    if [[ ! -f "$md" ]]; then
      echo "  ${C_RED}✗${C_RESET} $skill_name: missing SKILL.md"
      errors=$((errors + 1))
      continue
    fi

    decl_name="$(sed -n 's/^name:[[:space:]]*//p' "$md" | head -1 | tr -d ' "'\''\r')"
    if [[ -z "$decl_name" ]]; then
      echo "  ${C_RED}✗${C_RESET} $skill_name: SKILL.md has no 'name:' frontmatter"
      errors=$((errors + 1))
    elif [[ "$decl_name" != "$skill_name" ]]; then
      echo "  ${C_RED}✗${C_RESET} $skill_name: frontmatter name '$decl_name' != directory name"
      errors=$((errors + 1))
    fi

    if ! grep -qE '^description:' "$md"; then
      echo "  ${C_RED}✗${C_RESET} $skill_name: SKILL.md has no 'description:' frontmatter"
      errors=$((errors + 1))
    fi
  done

  local s
  for s in "${dir_skills[@]}"; do
    in_array "$s" "${arr_skills[@]}" || {
      echo "  ${C_RED}✗${C_RESET} $s: skill directory not listed in install.sh SKILLS array"
      errors=$((errors + 1))
    }
  done
  for s in "${arr_skills[@]}"; do
    [[ -d "$src/$s" ]] || {
      echo "  ${C_RED}✗${C_RESET} $s: in SKILLS array but no skills/$s directory"
      errors=$((errors + 1))
    }
  done

  # Every skill on disk (own directories and vendor symlinks alike) must be
  # listed in the README catalog and in index.html, and the skill counts those
  # two files advertise must match what is on disk. Vendor symlinks count even
  # when their target is missing (CI checks out without submodules).
  local readme="$SCRIPT_DIR/README.md" index="$SCRIPT_DIR/index.html"
  local total=0 listed item
  for item in "$src"/*; do
    [[ -d "$item" || -L "$item" ]] || continue
    skill_name="$(basename "$item")"
    total=$((total + 1))
    if ! grep -qF "](skills/$skill_name/SKILL.md)" "$readme"; then
      echo "  ${C_RED}✗${C_RESET} $skill_name: not listed in the README.md skill catalog"
      errors=$((errors + 1))
    fi
    if ! grep -qF "href=\"skills/$skill_name/SKILL.md\"" "$index"; then
      echo "  ${C_RED}✗${C_RESET} $skill_name: not listed in index.html"
      errors=$((errors + 1))
    fi
  done
  while read -r listed; do
    [[ -d "$src/$listed" || -L "$src/$listed" ]] || {
      echo "  ${C_RED}✗${C_RESET} $listed: in README.md but no skills/$listed directory"
      errors=$((errors + 1))
    }
  done < <(grep -o '](skills/[^/]*/SKILL.md)' "$readme" | sed 's#](skills/##;s#/SKILL.md)##')
  while read -r listed; do
    [[ -d "$src/$listed" || -L "$src/$listed" ]] || {
      echo "  ${C_RED}✗${C_RESET} $listed: in index.html but no skills/$listed directory"
      errors=$((errors + 1))
    }
  done < <(grep -o 'href="skills/[^/]*/SKILL.md"' "$index" | sed 's#href="skills/##;s#/SKILL.md"##')

  local badge tagline
  badge="$(grep -o 'badge/skills-[0-9]*-' "$readme" | head -1 | tr -dc '0-9')"
  if [[ "$badge" != "$total" ]]; then
    echo "  ${C_RED}✗${C_RESET} README.md skills badge says ${badge:-?} but skills/ has $total entries"
    errors=$((errors + 1))
  fi
  tagline="$(grep -o '<p class="tagline">[0-9]*' "$index" | head -1 | tr -dc '0-9')"
  if [[ "$tagline" != "$total" ]]; then
    echo "  ${C_RED}✗${C_RESET} index.html tagline says ${tagline:-?} skills but skills/ has $total entries"
    errors=$((errors + 1))
  fi

  # The em dash is banned from own prose (AGENTS.md), so it is checked here
  # instead of left to whoever is writing. Vendor skills are upstream's.
  local em_dash=$'\xe2\x80\x94'
  local -a scan=()
  local candidate
  for candidate in AGENTS.md README.md REVIEW.md index.html install.sh scripts .claude .github; do
    if [[ -e "$SCRIPT_DIR/$candidate" ]]; then scan+=("$SCRIPT_DIR/$candidate"); fi
  done
  for s in "${dir_skills[@]}"; do scan+=("$src/$s"); done
  local hit rel exempt skip
  while IFS= read -r hit; do
    rel="${hit#"$SCRIPT_DIR"/}"
    skip=false
    for exempt in "${EM_DASH_EXEMPT[@]}"; do
      if [[ "$rel" == "$exempt"* ]]; then skip=true; break; fi
    done
    if [[ "$skip" = true ]]; then continue; fi
    echo "  ${C_RED}✗${C_RESET} $rel:$(grep -n -m1 -- "$em_dash" "$hit" | cut -d: -f1): em dash in own prose (use a comma, colon, parentheses or period)"
    errors=$((errors + 1))
  done < <(grep -rIl -- "$em_dash" "${scan[@]}" 2>/dev/null)

  if [[ $errors -eq 0 ]]; then
    ok "$total skills valid and cataloged (${#dir_skills[@]} own, $(( total - ${#dir_skills[@]} )) vendor)"
    return 0
  fi
  echo ""
  echo "  ${C_RED}${C_BOLD}$errors problem(s) found.${C_RESET}"
  return 1
}

# Wire this repo into the author's own machine with edit-once symlinks.
# Cursor loads skills from a symlinked top-level dir, so a single dir symlink
# works there. Claude Code does NOT, so it needs per-skill symlinks instead.
link_machine() {
  resolve_source_dir
  local source_dir="$SOURCE_DIR"
  init_vendor_submodules
  link_vendor_skills "$source_dir"

  if [[ -d "$HOME/.cursor" ]]; then
    if [[ -e "$HOME/.cursor/skills" && ! -L "$HOME/.cursor/skills" ]]; then
      warn "Cursor: ~/.cursor/skills is a real directory, not a symlink; leaving it untouched."
    else
      ln -sfn "$source_dir" "$HOME/.cursor/skills"
      ok "Cursor       ~/.cursor/skills → $(tilde "$source_dir")"
    fi
  fi

  if [[ -d "$HOME/.claude" ]]; then
    mkdir -p "$HOME/.claude/skills"
    local entry name count=0
    for entry in "$source_dir"/*/; do
      name="$(basename "$entry")"
      ln -sfn "$source_dir/$name" "$HOME/.claude/skills/$name"
      count=$((count + 1))
    done
    ok "Claude Code  $count skills linked in ~/.claude/skills"
  fi

  if [[ ! -d "$HOME/.cursor" && ! -d "$HOME/.claude" ]]; then
    warn "Neither ~/.cursor nor ~/.claude exists, so there was nothing to link into."
  fi

  if [[ "$source_dir" == "$SCRIPT_DIR/skills" ]]; then install_launcher; fi
}

install_self() {
  banner "Linking this repo into this machine"
  link_machine
  finish
}

# Puts a `skills` command on the PATH that runs this script from any folder,
# so the whole routine is `skills update`. Never replaces someone else's.
install_launcher() {
  local dir target="" on_path=true
  target=$(command -v skills 2>/dev/null || true)
  if [[ -z "$target" ]]; then
    for dir in "$HOME/.local/bin" "$HOME/bin"; do
      if [[ ":$PATH:" == *":$dir:"* && -d "$dir" && -w "$dir" ]]; then target="$dir/skills"; break; fi
    done
  fi
  if [[ -z "$target" ]]; then
    mkdir -p "$HOME/.local/bin"
    target="$HOME/.local/bin/skills"
    on_path=false
  fi
  if [[ -e "$target" ]] && ! grep -qF "Launcher for $REPO_URL" "$target" 2>/dev/null; then
    warn "Another 'skills' command already lives at $(tilde "$target"); leaving it alone."
    return 0
  fi

  printf '#!/usr/bin/env bash\n# Launcher for %s, written by install.sh.\nexec "%s/install.sh" "$@"\n' \
    "$REPO_URL" "$SCRIPT_DIR" > "$target"
  chmod +x "$target"
  ok "Command      skills update ${C_DIM}· $(tilde "$target")${C_RESET}"
  [[ "$on_path" = true ]] || add_to_path "$HOME/.local/bin"
}

# $1 is not on the PATH: offers to add it to the shell's startup file, or
# prints the line to add when there is nobody to ask.
add_to_path() {
  local line="export PATH=\"\$HOME/.local/bin:\$PATH\"" rc=""
  case "${SHELL:-}" in
    */zsh) rc="$HOME/.zshrc" ;;
    */bash) rc="$HOME/.bashrc"; [[ ! -f "$HOME/.bash_profile" ]] || rc="$HOME/.bash_profile" ;;
  esac
  if [[ -n "$rc" ]] && grep -qF "$line" "$rc" 2>/dev/null; then
    echo "    ${C_DIM}open a new terminal for the skills command to be found${C_RESET}"
    return 0
  fi
  if [[ "$INTERACTIVE" = true && -n "$rc" ]]; then
    menu_select "Add $(tilde "$1") to your PATH?" \
      "Yes|append one line to $(tilde "$rc")" \
      "No|I will add it myself"
    if [[ "$MENU_INDEX" -eq 0 ]]; then
      printf '\n# Added by %s/install.sh for the skills command\n%s\n' "$SCRIPT_DIR" "$line" >> "$rc"
      echo "    ${C_DIM}open a new terminal for the skills command to be found${C_RESET}"
      return 0
    fi
  fi
  warn "$(tilde "$1") is not on your PATH. Add this line to your shell's startup file:"
  echo "      $line" >&2
}

# Fast-forwards this clone to its upstream. When that brings in new commits it
# starts the freshly pulled script in place of this one, so the rest of the run
# uses the new skill lists and the new code.
pull_repo() {
  local before after count
  if [[ -n "${SKILLS_PULLED:-}" ]]; then
    ok "Repo updated ${C_DIM}· $SKILLS_PULLED${C_RESET}"
    return 0
  fi

  before=$(git -C "$SCRIPT_DIR" rev-parse HEAD)
  if ! spin "Pulling the repo" git -C "$SCRIPT_DIR" pull --ff-only --quiet; then
    echo "  ${C_RED}✗ Could not pull the repo${C_RESET}"
    printf '%s\n' "$RUN_OUT" | grep -v '^[[:space:]]*$' | tail -3 | sed 's/^/      /'
    return 1
  fi
  after=$(git -C "$SCRIPT_DIR" rev-parse HEAD)
  if [[ "$before" == "$after" ]]; then
    ok "Repo already up to date"
    return 0
  fi

  count="$(git -C "$SCRIPT_DIR" rev-list --count "$before..$after") new commits"
  [[ "$count" != "1 new commits" ]] || count="1 new commit"
  SKILLS_PULLED="$count" SKILLS_BANNER_SHOWN="$BANNER_SHOWN" exec "$BASH" "$SCRIPT_DIR/install.sh" update
}

# The whole routine in one go: pull the repo, move the vendor packs to their
# latest upstream, and re-link every skill into this machine.
update_all() {
  require_clone update
  banner "Updating skills"
  if [[ "$IS_TTY" = false && -z "${SKILLS_PULLED:-}" ]]; then echo "Updating skills"; fi

  local pulled=true
  pull_repo || pulled=false
  if [[ "$pulled" = true ]]; then
    echo ""
    fetch_vendors
    echo ""
  else
    warn "Skipping the vendor update until the pull works."
  fi

  link_machine
  if [[ "$pulled" = true ]]; then vendor_next_steps; fi
  [[ "$VENDOR_PENDING" = true || "$pulled" = false ]] || finish
  [[ "$pulled" = true && $VENDOR_FAILED -eq 0 ]]
}

# Installs one skill into $3. Sets INSTALL_RESULT to installed or skipped.
# Pass "quiet" as $4 when the caller reports progress itself.
install_skill() {
  local source_dir="$1" skill_name="$2" target="$3" quiet="${4:-}"
  local src="$source_dir/$skill_name"
  local dest="$target/$skill_name"

  if [[ ! -d "$src" ]]; then
    if [[ "$quiet" == quiet ]]; then printf '\r\033[K'; fi
    echo "Error: Skill '$skill_name' not found in $source_dir" >&2
    return 1
  fi

  INSTALL_RESULT=skipped
  if [[ -d "$dest" && "$FORCE" = false && "$EXISTING_POLICY" != overwrite ]]; then
    if [[ "$EXISTING_POLICY" == skip ]] || ! confirm_overwrite "$dest"; then
      [[ "$quiet" == quiet ]] || echo "  Skipped $skill_name"
      return 0
    fi
  fi

  mkdir -p "$target"
  rm -rf "$dest"
  if [[ "$SYMLINK" = true ]]; then
    ln -sfn "$src" "$dest"
    [[ "$quiet" == quiet ]] || echo "  Linked $skill_name -> $dest"
  else
    cp -r "$src" "$dest"
    [[ "$quiet" == quiet ]] || echo "  Installed $skill_name -> $dest"
  fi
  INSTALL_RESULT=installed
}

# Installs the skills named after $2 into $2. With a keyboard it asks once what
# to do with the ones already there and shows a progress bar; otherwise it logs
# one line per skill and confirms each overwrite as before.
install_many() {
  local source_dir="$1" target="$2"; shift 2
  local total=$# name existing=0 current=0 installed=0 skipped="" quiet=""

  if [[ "$INTERACTIVE" = true && "$FORCE" = false && "$EXISTING_POLICY" == ask ]]; then
    for name in "$@"; do
      if [[ -d "$target/$name" ]]; then existing=$((existing + 1)); fi
    done
    if (( existing > 0 )); then
      menu_select "$existing of $total already exist in $(tilde "$target")" \
        "Overwrite|replace them with the version from this repo" \
        "Skip existing|keep what is there and install the rest" \
        "Cancel|leave everything as it is"
      case "$MENU_INDEX" in
        0) EXISTING_POLICY=overwrite ;;
        1) EXISTING_POLICY=skip ;;
        *) echo "  ${C_DIM}Cancelled. Nothing was changed.${C_RESET}"; exit 0 ;;
      esac
    fi
  fi
  if [[ "$IS_TTY" = true && ( "$INTERACTIVE" = true || "$FORCE" = true ) ]]; then quiet=quiet; fi

  if [[ -z "$quiet" ]]; then
    local plural="s"
    if (( total == 1 )); then plural=""; fi
    echo "Installing $total skill$plural to $target..."
  fi
  for name in "$@"; do
    current=$((current + 1))
    if [[ -n "$quiet" ]]; then progress "$current" "$total" "$name"; fi
    install_skill "$source_dir" "$name" "$target" "$quiet"
    if [[ "$INSTALL_RESULT" == installed ]]; then
      installed=$((installed + 1))
    else
      skipped+="${skipped:+, }$name"
    fi
  done

  if [[ -n "$quiet" ]]; then
    local verb="copied into" noun="skills"
    if [[ "$SYMLINK" = true ]]; then verb="linked into"; fi
    if (( installed == 1 )); then noun="skill"; fi
    printf '\r\033[K'
    ok "$installed $noun $verb $(tilde "$target")"
    if [[ -n "$skipped" ]]; then echo "    ${C_DIM}kept as they were: $skipped${C_RESET}"; fi
  fi
}

pick_platform() {
  local platforms
  platforms=$(detect_platforms)

  if [[ -z "$platforms" ]]; then
    echo "No supported platform detected (checked ~/.cursor, ~/.claude)."
    echo "Use --target <dir> to specify an install directory."
    exit 1
  fi

  local platform_arr=()
  read -ra platform_arr <<< "$platforms"

  if [[ ${#platform_arr[@]} -eq 1 ]]; then
    TARGET_DIR="${platform_arr[0]#*:}"
    local name="${platform_arr[0]%%:*}"
    if [[ "$IS_TTY" = true ]]; then
      ok "Found $name ${C_DIM}·${C_RESET} installing into $(tilde "$TARGET_DIR")"
    else
      echo "Detected platform: $name"
      echo "Install directory: $TARGET_DIR"
    fi
    return
  fi

  local p
  if [[ "$INTERACTIVE" = true ]]; then
    local -a items=()
    local label
    for p in "${platform_arr[@]}"; do
      label="Cursor"
      if [[ "${p%%:*}" == claude ]]; then label="Claude Code"; fi
      items+=("$label|$(tilde "${p#*:}")")
    done
    menu_select "Where should they go?" "${items[@]}"
    TARGET_DIR="${platform_arr[$MENU_INDEX]#*:}"
    return
  fi

  echo "Multiple platforms detected:"
  local i=1
  for p in "${platform_arr[@]}"; do
    echo "  $i) ${p%%:*} (${p#*:})"
    i=$((i + 1))
  done

  printf "Pick a platform [1-%d]: " "${#platform_arr[@]}"
  local choice
  read -r choice
  choice=$((choice - 1))

  if [[ $choice -lt 0 ]] || [[ $choice -ge ${#platform_arr[@]} ]]; then
    echo "Invalid choice." >&2
    exit 1
  fi

  TARGET_DIR="${platform_arr[$choice]#*:}"
}

pick_skills() {
  local entry idx
  if [[ "$INTERACTIVE" = true ]]; then
    local -a items=()
    for entry in "${SKILLS[@]}"; do
      items+=("${entry%%:*}|${entry#*:}")
    done
    multi_select "Which skills?" "${items[@]}"
    for idx in $PICKED; do
      entry="${SKILLS[$idx]}"
      SELECTED_SKILLS+=("${entry%%:*}")
    done
    if [[ ${#SELECTED_SKILLS[@]} -eq ${#SKILLS[@]} ]]; then INSTALL_ALL=true; fi
    return
  fi

  echo ""
  echo "Available skills:"
  local i=1
  for entry in "${SKILLS[@]}"; do
    echo "  $i) ${entry%%:*} -- ${entry#*:}"
    i=$((i + 1))
  done
  echo "  a) Install all"

  printf "Pick skills (comma-separated numbers, or 'a' for all): "
  local selection
  read -r selection

  if [[ "$selection" = "a" ]]; then
    INSTALL_ALL=true
    return
  fi

  local picks=() p
  IFS=',' read -ra picks <<< "$selection"
  for p in "${picks[@]}"; do
    p=$(echo "$p" | tr -d ' ')
    idx=$((p - 1))
    if [[ $idx -ge 0 ]] && [[ $idx -lt ${#SKILLS[@]} ]]; then
      entry="${SKILLS[$idx]}"
      SELECTED_SKILLS+=("${entry%%:*}")
    fi
  done

  if [[ ${#SELECTED_SKILLS[@]} -eq 0 ]]; then
    echo "No valid skills selected." >&2
    exit 1
  fi
}

# Shown when the script runs bare inside a clone: every action without having
# to remember its flag.
home_menu() {
  banner
  menu_select "What do you want to do?" \
    "Install skills|choose what to copy and where" \
    "Update|pull this repo, update vendor packs, re-link everything" \
    "Check catalogs|validate skills, README.md and index.html"
  case "$MENU_INDEX" in
    1) UPDATE=true ;;
    2) CHECK=true ;;
  esac
}

main() {
  local bare=false
  if [[ $# -eq 0 ]]; then bare=true; fi

  while [[ $# -gt 0 ]]; do
    case "$1" in
      update) UPDATE=true; shift ;;
      --no-pr) NO_PR=true; shift ;;
      --all) INSTALL_ALL=true; shift ;;
      --skill) SINGLE_SKILL="$2"; shift 2 ;;
      --target) TARGET_DIR="$2"; shift 2 ;;
      --force) FORCE=true; shift ;;
      --symlink) SYMLINK=true; shift ;;
      --self) SELF=true; shift ;;
      --check) CHECK=true; shift ;;
      --update-vendor)
        UPDATE_VENDOR=true; shift
        while [[ $# -gt 0 && "$1" != -* ]]; do VENDOR_ONLY+=("$1"); shift; done
        ;;
      -h|--help) usage; exit 0 ;;
      *) echo "Unknown option: $1" >&2; usage; exit 1 ;;
    esac
  done

  local in_repo=false
  if [[ -d "$SCRIPT_DIR/skills" && -f "$SCRIPT_DIR/.gitmodules" ]]; then in_repo=true; fi

  if [[ "$bare" = true && "$INTERACTIVE" = true ]]; then
    if [[ "$in_repo" = true ]]; then home_menu; else banner; fi
  fi

  if [[ "$CHECK" = true ]]; then
    banner "Checking skills and catalogs"
    if check_skills; then exit 0; else exit 1; fi
  fi

  if [[ "$UPDATE" = true ]]; then
    update_all
    return
  fi

  if [[ "$SELF" = true ]]; then
    install_self
    return
  fi

  if [[ "$UPDATE_VENDOR" = true ]]; then
    update_vendor
    return
  fi

  banner "Installing skills"
  resolve_source_dir
  local source_dir="$SOURCE_DIR"

  # Vendor skills only exist next to a full clone with its submodules, not in
  # the shallow download a remote install works from.
  if [[ "$in_repo" = true ]]; then
    init_vendor_submodules
    link_vendor_skills "$source_dir"
  fi

  if [[ -z "$TARGET_DIR" ]]; then
    pick_platform
  fi

  local -a names=()
  local entry
  if [[ -n "$SINGLE_SKILL" ]]; then
    names=("$SINGLE_SKILL")
  else
    if [[ "$INSTALL_ALL" = false ]]; then pick_skills; fi
    if [[ "$INSTALL_ALL" = true ]]; then
      for entry in "${SKILLS[@]}"; do names+=("${entry%%:*}"); done
    else
      names=("${SELECTED_SKILLS[@]}")
    fi
  fi

  # The SKILLS array only lists own skills, so vendor skills (the symlinks in
  # $source_dir) are added here when everything is being linked.
  if [[ "$SYMLINK" = true && "$INSTALL_ALL" = true && "$in_repo" = true ]]; then
    local link
    for link in "$source_dir"/*; do
      if [[ -L "$link" ]]; then names+=("$(basename "$link")"); fi
    done
  fi

  install_many "$source_dir" "$TARGET_DIR" "${names[@]}"
  finish
}

main "$@"
