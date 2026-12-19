# Review instructions

Failure in this repo means one of three things: a skill that installs broken or does something its description does
not say, `install.sh` damaging a user's `~/.claude/skills` or `~/.cursor/skills`, or a change reaching `main` (which
people install from with `curl ... | bash`) without passing the checks. That's always Important.

- A claim about behavior needs a file and a line as evidence.
- If a problem is part of a pattern (the same wording in several skills, the same mistake in several catalog rows),
  say so, so every case gets fixed.
- When `install.sh` or `scripts/check.sh` changes, check it still runs on Bash 3.2 (no associative arrays, `mapfile`,
  `${var,,}`, or `"${arr[@]}"` on an array that may be empty) and that piped output has no escape codes or prompts.
- When a skill's description changes, check its trigger phrases against the other skills' descriptions. Two skills
  that fire on the same phrase is a bug.
- When a skill gains a step that posts, pushes, merges, or deletes, check the user confirms first.
- When a vendor pointer changes, check the `VENDOR_SKILLS` pin, the README vendor table, and the symlinks agree.
- Skip `vendor/`, `skills/footer-design/data/`, and anything `scripts/check.sh` already checks (catalog sync, skill
  counts, frontmatter, em dashes, shellcheck).
- Style and wording are a Nit. Report five of those at most.
