# AGENTS.md

Instructions for AI agents working in this repo.

## Repo structure

```
skills/
├── skills/                  # All discoverable skills (own + vendor symlinks)
│   ├── miguel-review/       # Own skill (regular directory)
│   ├── impeccable -> ../vendor/impeccable/.claude/skills/impeccable  # Vendor symlink
│   └── ...
├── vendor/                  # Third-party skill repos (git submodules)
│   └── impeccable/          # pbakaus/impeccable
├── install.sh               # Install script with vendor support + `--check` validator
├── README.md                # Public catalog: every skill, badge count, vendor version table
├── index.html               # GitHub Pages landing page: mirrors the README catalog
└── AGENTS.md                # This file
```

`~/.cursor/skills` is a symlink to `skills/`. `~/.claude/skills` is a real directory whose entries are per-skill symlinks back into `skills/` -- Claude Code does not load skills from a symlinked top-level directory, so the per-skill symlinks are how it picks them up while live edits in this repo still take effect. Any skill directory (or symlink) inside `skills/` with a `SKILL.md` is automatically available to agents in both Cursor and Claude Code.

Re-create the per-skill symlinks if anything drifts:

```bash
./install.sh --symlink --all --force --target ~/.claude/skills
```

`./install.sh --self` does that wiring for both editors and also writes a `skills` launcher into `~/.local/bin` (or
`~/bin`), so the script runs from any folder. The everyday command is then `skills update`: it runs
`git pull --ff-only`, restarts itself if the pull brought new commits, updates every vendor to its latest upstream
and publishes that as a merged pull request (the same as `--update-vendor`, see below), and re-links everything. If
the pull fails it still re-links, skips the vendor update, and exits non-zero.

## Adding a new own skill

Own skills are skills you write and maintain yourself. They live as regular directories under `skills/`.

1. Create the directory and SKILL.md:

```
skills/<skill-name>/
├── SKILL.md              # Required
├── references/           # Optional -- detailed docs the agent reads on demand
│   └── some-reference.md
└── examples.md           # Optional
```

2. SKILL.md must have YAML frontmatter with `name` and `description`:

```yaml
---
name: my-skill-name
description: >-
  What this skill does and when to use it. Include trigger phrases
  so the agent knows when to activate it. Use when the user mentions
  X, Y, or Z.
---
```

3. Register the skill in `install.sh` by adding an entry to the `SKILLS` array:

```bash
SKILLS=(
  ...existing entries...
  "my-skill-name:Short description for the install picker"
)
```

4. **MANDATORY: Add the skill to `README.md`**. Every skill registered in `install.sh` must appear in the README's
   skill catalog under an appropriate `###` section. If no existing section fits, create a new one. **Do not skip this
   step.** The README is the public catalog -- a skill missing from it is effectively undiscoverable. If the skill is
   adapted from a vendor (e.g. gstack), credit the source in the description with a link.

5. **MANDATORY: Update the two skill counts and `index.html`.** See [Keeping the catalogs in sync](#keeping-the-catalogs-in-sync).

6. Run `./install.sh --check` and fix anything it reports. CI runs the same check and fails on any drift.

7. Commit the new directory, the updated `install.sh`, `README.md`, and `index.html` together in a single commit.

### Own skill conventions

- **Name**: lowercase, hyphens, max 64 chars (e.g. `miguel-review`, `gh-issue-creator`)
- **Description**: third person, includes both WHAT it does and WHEN to use it
- **SKILL.md body**: under 500 lines; use reference files for detailed content
- **Reference files**: one level deep only (link from SKILL.md, never chain references)
- **No narration comments**: don't add comments that just repeat what the code does
- **No em dashes**: never write the em dash character (U+2014) in prose, code comments, or output templates. Use a comma for a short pause, a colon for an explanation, parentheses for a longer aside, or a period to separate ideas (the rule is in the Mechanics table of `skills/writing-voice/SKILL.md`). Leave it only where it is data (scanner rules that detect it, quoted "before" examples, test fixtures, scraped content). The one prose exception is `writing-google-style`, which follows Google style and its unspaced em dash

## Adding a new vendor skill set

Vendor skills come from external repos maintained by other people. They live as git submodules under `vendor/` with symlinks in `skills/`.

1. Add the submodule:

```bash
git submodule add https://github.com/<owner>/<repo> vendor/<name>
```

2. Add an entry to the `VENDOR_SKILLS` array in `install.sh`:

```bash
VENDOR_SKILLS=(
  ...existing entries...
  "<name>:<owner>/<repo>:<path-to-skills-dir-inside-repo>"
)
```

The format is `name:github-repo:skills-path`. For example, Impeccable stores its skills in `.claude/skills`, so its entry is:

```
"impeccable:pbakaus/impeccable:.claude/skills"
```

3. Create symlinks from `skills/` to each skill in the vendor repo:

```bash
for skill_dir in vendor/<name>/<skills-path>/*/; do
  ln -sf "../vendor/<name>/<skills-path>/$(basename "$skill_dir")" "skills/$(basename "$skill_dir")"
done
```

4. **MANDATORY: Add the vendor skill set to `README.md`**. Same rule as own skills -- every vendor skill exposed via
   `skills/` must appear in the README catalog, with a link to the upstream repo, **and** add a row to the
   "Vendor skills" table (source, version or date, which skills are linked). Do not skip this step.

5. **MANDATORY: Update the two skill counts and `index.html`.** See [Keeping the catalogs in sync](#keeping-the-catalogs-in-sync).

6. Run `./install.sh --check` and fix anything it reports.

7. Commit `.gitmodules`, the `vendor/<name>` submodule, the new symlinks, the updated `install.sh`, `README.md`, and
   `index.html` together.

### Pinning a subset of a vendor's skills

The `VENDOR_SKILLS` entry takes an optional 4th field listing which skills to link. Without it, `install.sh` links
**every** directory under the vendor's skills path, so when upstream adds skills they silently appear in `skills/`
(and then fail `--check` because they are not in the catalogs). **Every vendor is pinned**, including the ones
whose skills are all linked, e.g. `"emil:emilkowalski/skill:skills:review-animations,emil-design-eng"`. That keeps a
vendor update mechanical, which is what lets the script publish it without a person. Keep it that way: a new vendor
entry always gets the 4th field, and linking one more upstream skill means adding its name there plus its catalog
row and card.

When the vendor repo *is* one skill (its `SKILL.md` sits at the repo root), use `.` as the skills path. It is
linked under the vendor name, e.g. `"anatomy:wheresryan22/anatomy:."` → `skills/anatomy -> ../vendor/anatomy`.

### Vendor skill rules

- **Never edit files inside `vendor/`**. Those are managed by the upstream repo. To make changes, contribute upstream or override with an own skill of the same name (own skills take priority over vendor symlinks).
- **Name conflicts**: if an own skill and a vendor skill share the same name, the own skill wins. The `link_vendor_skills` function in `install.sh` skips symlink creation when a non-symlink directory already exists.
- **Updating vendors**: run `./install.sh --update-vendor` to pull latest from all vendor submodules and re-link, or `./install.sh --update-vendor <name>...` for only some of them.

## Updating vendor skills

```bash
./install.sh --update-vendor
```

Pass vendor names to update only those: `./install.sh --update-vendor impeccable cloudflare`.

For each vendor this runs `git submodule update --init --remote --merge`, re-creates the symlinks, and **stages the
new submodule pointer**. Staging matters: every other `install.sh` invocation runs `git submodule update --init`,
which checks each submodule out at the pointer in the index, so an unstaged bump would be undone (the script now
says so when it happens). A vendor that fails to update is reported with git's error and the rest still run; the
exit code is non-zero if any failed.

The report shows, per vendor, the old → new version and the number of new commits. Under a vendor it notes new
upstream skills that were not linked (every vendor is pinned, so they are opt-in), newly linked skills, and dangling
symlinks.

The script then finishes the update itself. It writes each vendor's version into the `README.md` vendor table
(`v<version> (<date>)` from the vendor's `plugin.json` or `SKILL.md` frontmatter, else `<last tag>+ main (<date>)`,
else `main (<date>)`), regenerates the "also ships" list of a row that has one, replaces the version quoted next to
the vendor's repo link in `README.md` and `index.html`, and stages all of it. Then it commits on a
`vendor-update-<hash>` branch, pushes, opens a pull request with `gh`, waits for CI, squash-merges, and pulls. The
branch name is derived from the content, so the same update is never pushed twice.

It does not publish, and prints a prompt for a coding agent instead, when any of these holds: `--no-pr` was passed, a
vendor symlink is dangling, `--check` fails, the clone is not on the default branch, or there are tracked changes
outside `vendor/`, `README.md` and `index.html`. Without `gh` it pushes the branch and prints the compare link. If CI
fails, the pull request is left open and the clone is back on the default branch.

If you are the agent handed that prompt, the versions are already written and staged. What is left:

1. Fix what the report flags. A newly linked skill needs a README row and an `index.html` card (or drop it from the
   vendor's pin in `VENDOR_SKILLS`). A dangling symlink means upstream renamed or split a skill: re-point or delete
   the symlink and update the `VENDOR_SKILLS` filter, the README row, and the `index.html` card to the new name.
2. Run `./install.sh --check`, then commit. The pointers are already staged:

```bash
git add skills README.md index.html install.sh
git commit -m "update <name> to v<new-version>"
```

To back out of an update before committing: `git restore --staged vendor/<name> && git submodule update vendor/<name>`.

## Keeping the catalogs in sync

Three places must agree with the contents of `skills/` (own directories **and** vendor symlinks). `./install.sh --check`
verifies all of them and CI fails on any mismatch, so run it before every commit that touches `skills/`:

| Place | What to update |
|-------|----------------|
| `README.md` catalog | One row per skill linking `skills/<name>/SKILL.md` (🟦 own, 🟧 vendor), under a `###` section |
| `README.md` badge | `badge/skills-<N>-...` where N = number of entries in `skills/` |
| `index.html` | One `<div class="skill">` card per skill (same sections and order as the README) and the `<p class="tagline">N agent skills ...` count |

The check reports, per skill, which file is missing it, and flags catalog entries whose directory no longer exists.

## Editing `install.sh`

- **Bash 3.2.** macOS still ships it, so no associative arrays, `mapfile`, `${var,,}`, `read -t` with fractions, or
  `"${arr[@]}"` on an array that may be empty (it is an "unbound variable" error under `set -u`).
- **Fancy output is terminal-only.** Colors, spinners and the progress bar are gated on `IS_TTY`; the arrow-key menus
  on `INTERACTIVE` (a keyboard reachable through `/dev/tty`). Piped and CI runs must stay plain text with no escape
  codes and no new prompts, so route output through the existing helpers (`ok`, `warn`, `banner`, `spin`,
  `menu_select`, `multi_select`) instead of hand-written escapes.
- **One accent color.** `C_ACCENT` for anything interactive or branded, and green/yellow/red only for outcomes
  (done, needs attention, failed). No other colors.
- **Anything redrawn must fit on one line.** The menus move the cursor up by a fixed number of rows, so a row that
  wraps corrupts the screen. Cut text with `fit` against `TERM_COLS`.
- CI runs `shellcheck install.sh`, `install.sh --help` and `install.sh --check`. Run all three before committing.

## Key files

| File | Purpose |
|------|---------|
| `install.sh` | Installs skills to `~/.cursor/skills` or `~/.claude/skills`. Contains the `SKILLS` and `VENDOR_SKILLS` registries. Pass `--symlink` to link skills instead of copying them, which is how `~/.claude/skills` is wired. `--check` validates frontmatter, the `SKILLS` array, and both catalogs. |
| `README.md` | Public catalog, skills badge, and vendor version table. Must list every skill in `skills/`. |
| `index.html` | GitHub Pages landing page. Must list every skill in `skills/`, with the same count in its tagline. |
| `.gitmodules` | Git submodule definitions for vendor skills |
| `skills/` | The single directory both platforms read from |
| `vendor/` | Git submodules for third-party skill repos |
