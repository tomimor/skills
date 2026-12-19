# AGENTS.md

Instructions for AI agents working in this repo. It is a catalog of agent skills: own skills are directories in
`skills/`, third-party ones are git submodules in `vendor/` exposed through symlinks in `skills/`, and `install.sh`
installs them. `main` is what people install from (`curl ... | bash`) and what GitHub Pages serves, so a broken `main`
reaches users directly.

## Checks

- `bash scripts/check.sh` runs everything CI runs: shellcheck, `install.sh --help`, `install.sh --check`, and a smoke
  test that installs every skill into a throwaway folder. Run it before saying a change is done. In cloud sessions a
  Stop hook (`.claude/hooks/on-stop.sh`) runs it when you finish and hands back any failure.
- `./install.sh --check` alone is the fast part: frontmatter, the `SKILLS` array, both catalogs and their counts, and
  the em-dash rule. It names the file and skill for each problem.

## How skills reach the editors

`~/.cursor/skills` is a symlink to `skills/`. `~/.claude/skills` is a real directory of per-skill symlinks, because
Claude Code does not load skills from a symlinked top-level directory. Live edits in this repo take effect in both.

`./install.sh --self` wires both editors and installs a `skills` launcher. `skills update` is then the everyday
command: pull, update vendors, re-link. If the Claude Code links drift:

```bash
./install.sh --symlink --all --force --target ~/.claude/skills
```

## Adding an own skill

1. Create `skills/<name>/SKILL.md` with `name` (same as the directory) and `description` in YAML frontmatter.
   Reference files, examples and scripts are optional.
2. Add `"<name>:<short description>"` to the `SKILLS` array in `install.sh`.
3. Add the skill to both catalogs and bump both counts (see [Catalogs](#catalogs)). If it is adapted from someone
   else's skill, credit the source with a link.
4. Run `bash scripts/check.sh`, then commit the skill, `install.sh`, `README.md` and `index.html` in one commit, so the
   catalog never lists a skill that is not there.

### Conventions for own skills

- **Name**: lowercase, hyphens, max 64 chars (e.g. `miguel-review`, `gh-issue-creator`).
- **Description**: third person, saying what the skill does and when to use it. The description alone decides
  whether an agent loads the skill, so include trigger phrases and keep them from overlapping another skill's.
- **Length**: `SKILL.md` under 500 lines. Detail goes in reference files linked straight from `SKILL.md`, because
  chains of references get partially read.
- **Rules are plain sentences with their reason**, stated once. Capitalized emphasis ("NEVER", "MUST") makes current
  models apply a rule everywhere, and a rules section repeated as an anti-patterns section only costs tokens.
- **Name capabilities, not one agent's tools**: "the agent's question tool", "a real browser". Give the per-agent
  name in parentheses where it helps. Paths are relative to the skill folder, since `/Users/...` works on one machine.
- **Something that has to hold every time goes in a script or check**, with one sentence in the skill saying why.
- **No narration comments** that repeat what the code does.
- **No em dashes** (U+2014) in prose, code comments, or output templates, because agents copy them into what they
  write. `--check` enforces this. The paths that may contain one (scraped data, fixtures, `writing-google-style`,
  which follows Google style, and `writing-voice` until its rewrite lands) are listed in `EM_DASH_EXEMPT` in
  `install.sh`.

## Vendor skills

- **Files inside `vendor/` belong to upstream**, and the next update overwrites local changes. To change a vendor
  skill, contribute upstream or add an own skill with the same name: own skills win, because `link_vendor_skills`
  skips a name that already exists as a real directory. A deny rule blocks edits under `vendor/`.
- **Every vendor is pinned**: the 4th field of its `VENDOR_SKILLS` entry lists the skills to link, e.g.
  `"emil:emilkowalski/skill:skills:review-animations,emil-design-eng"`. Without it `install.sh` links every directory
  upstream ships, so new upstream skills would appear in `skills/` unannounced and fail `--check`. Pinning keeps a
  vendor update mechanical, which is what lets the script publish it without a person. Linking one more upstream
  skill means adding its name to the pin, plus its catalog row and card.

### Adding a vendor

1. `git submodule add https://github.com/<owner>/<repo> vendor/<name>`
2. Add `"<name>:<owner>/<repo>:<skills-path>:<skill>,<skill>"` to `VENDOR_SKILLS` in `install.sh`. Impeccable keeps
   its skills in `.claude/skills`, so its entry is `"impeccable:pbakaus/impeccable:.claude/skills:impeccable"`. When
   the vendor repo is one skill (`SKILL.md` at its root), the path is `.` and it is linked under the vendor name:
   `"anatomy:wheresryan22/anatomy:."` gives `skills/anatomy -> ../vendor/anatomy`.
3. Symlink each pinned skill: `ln -s "../vendor/<name>/<skills-path>/<skill>" "skills/<skill>"`
4. Add each skill to both catalogs with a link to the upstream repo, add a row to the "Vendor skills" table in
   `README.md` (source, version or date, which skills are linked), and bump both counts.
5. Run `bash scripts/check.sh`, then commit `.gitmodules`, `vendor/<name>`, the symlinks, `install.sh`, `README.md`
   and `index.html` together.

### Updating vendors

`./install.sh --update-vendor [name...]` (or `skills update`) does the whole update: it bumps the submodules,
re-links, writes the new versions into `README.md` and `index.html`, stages everything, and publishes it as a pull
request from a `vendor-update-<hash>` branch that it squash-merges once CI passes. `--no-pr` keeps the update local.

Two things the script's output does not make obvious:

- The submodule bump is staged on purpose. Every other `install.sh` run (including the smoke test in
  `scripts/check.sh`) does `git submodule update --init`, which resets each submodule to the pointer in the index, so
  an unstaged bump is undone.
- It does not publish, and prints a prompt for a coding agent instead, when a vendor symlink dangles, `--check`
  fails, the clone is not on the default branch, or there are tracked changes outside `vendor/`, `README.md` and
  `index.html`. If CI fails, the pull request is left open and the clone is back on the default branch.

If you are the agent handed that prompt, the versions are already written and staged. What is left:

1. Fix what the report flags. A newly linked skill needs a README row and an `index.html` card (or drop it from the
   vendor's pin). A dangling symlink means upstream renamed or split a skill: re-point or delete the symlink and
   update the pin, the README row, and the `index.html` card to the new name.
2. Run `./install.sh --check`, then commit. The pointers are already staged:

```bash
git add skills README.md index.html install.sh
git commit -m "update <name> to v<new-version>"
```

To back out of an update before committing: `git restore --staged vendor/<name> && git submodule update vendor/<name>`.

## Catalogs

Three places have to agree with the contents of `skills/` (own directories and vendor symlinks). `--check` verifies
all of them and says which file is missing which skill.

| Place | What to update |
|-------|----------------|
| `README.md` catalog | One row per skill linking `skills/<name>/SKILL.md` (🟦 own, 🟧 vendor), under a `###` section |
| `README.md` badge | `badge/skills-<N>-...` where N = number of entries in `skills/` |
| `index.html` | One `<div class="skill">` card per skill (same sections and order as the README) and the `<p class="tagline">N agent skills ...` count |

## Editing `install.sh`

- **Bash 3.2.** macOS still ships it, so no associative arrays, `mapfile`, `${var,,}`, `read -t` with fractions, or
  `"${arr[@]}"` on an array that may be empty (it is an "unbound variable" error under `set -u`). The same goes for
  `scripts/check.sh`.
- **Fancy output is terminal-only.** Colors, spinners and the progress bar are gated on `IS_TTY`; the arrow-key menus
  on `INTERACTIVE` (a keyboard reachable through `/dev/tty`). Piped and CI runs stay plain text with no escape codes
  and no new prompts, so route output through the existing helpers (`ok`, `warn`, `banner`, `spin`, `menu_select`,
  `multi_select`) instead of hand-written escapes.
- **One accent color.** `C_ACCENT` for anything interactive or branded, and green/yellow/red only for outcomes
  (done, needs attention, failed).
- **Anything redrawn fits on one line.** The menus move the cursor up by a fixed number of rows, so a row that wraps
  corrupts the screen. Cut text with `fit` against `TERM_COLS`.

## Guardrails

`.claude/settings.json` holds deny rules for the few things that cannot be taken back or that would weaken the
checks. If a command is refused, that is why, and the answer is to tell the user rather than find another route:

- Discarding work: `git reset --hard`, `git checkout -- <path>`, `git clean`, `git stash drop` or `clear`.
- Merging a pull request. `main` is what users install from, so merging stays with the owner (the vendor update in
  `install.sh` is the one automated exception, and it waits for CI).
- Editing `vendor/` (upstream's files), and editing the checks themselves: `scripts/check.sh`, `.claude/hooks/`,
  `.claude/settings*.json`. A session that could rewrite its own checks could not be held to them. If one of those
  files needs to change, say what and why, and the owner makes the edit.

`REVIEW.md` tells reviewers (human or agent) what counts as a failure here and what to skip.
