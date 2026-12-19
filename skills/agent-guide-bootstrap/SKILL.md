---
name: agent-guide-bootstrap
description: >-
  Bootstrap a complete agent guide system for a repo: generates AGENTS.md
  (always-on), .agents/{domain}.md (loaded on demand), CLAUDE.md (redirect),
  and .agents/design-decisions.md using progressive disclosure and
  canonical references instead of stale embedded code. Use when the user
  mentions setting up AGENTS.md, bootstrapping an agent guide, configuring
  CLAUDE.md for a repo, "set up agent context", or onboarding a new repo
  for AI coding agents.
---

# Agent Guide Bootstrap

Generate the agent-guide system for a repo so AI coding assistants (Claude Code, Cursor, Copilot, Codex) get the context they cannot work out for themselves.

**The system uses progressive disclosure**: a short always-on `AGENTS.md` + on-demand domain guides + canonical reference files. One source of truth: tool-specific files like `CLAUDE.md` are thin redirects.

## What belongs in a guide

Current models read the code, so a guide earns its place only with what the code does not show:

- The exact commands (check, test, lint), because agents guess these wrong.
- Constraints that are invisible in the code: a legacy service still in use, a pattern that works but is being retired, a file that looks editable and is generated.
- Conventions, each with its reason.

Leave out the folder tree, the tech stack, and generic workflow advice ("plan first", "keep diffs small"). The model sees or already does those, and descriptions of code go stale.

## Additional triggers

Beyond the description's "Use when…" phrases, also invoke when:

- User joined a new repo and wants AI agents productive.
- User notices an agent making the same mistake twice and wants to encode the rule.

## Rules

1. **Point to canonical reference files instead of embedding code.** Write `Canonical example: src/routes/users-routes.ts`. The codebase is always up to date, and an embedded example is not.
2. **Write every rule as a plain sentence with its reason.** "Use the auth helper in API routes, because it refreshes expired tokens." Capitals and bare prohibitions ("NEVER", "Do NOT") make current models apply a rule everywhere, including where it was never meant.
3. **Lead domain guides with what is easy to get wrong here.** Agents discover the right patterns from existing code. They cannot discover which valid-looking patterns this codebase has rejected, so that list is the most valuable part of a guide.
4. **Move rules that cannot be broken out of the prose.** A guide is a request. For each such rule, propose the enforcement that fits: a permission deny rule, a hook, a lint rule, or a CI check. Keep one plain sentence in the guide so the agent knows why it was stopped. Anything a formatter or linter can check goes there and not in the guide at all.
5. **Keep `AGENTS.md` as short as it can be** (aim for under 60 lines). It loads on every turn. Anything domain-specific moves to `.agents/{domain}.md`.
6. **Exact commands, not descriptions.** `pnpm biome check --write path/to/file.ts`, not "run the linter".

## Workflow

### 1. Explore the repo

Read these:
- Manifest files: `package.json` / `pyproject.toml` / `Gemfile` / `Cargo.toml` / `go.mod`
- Top-level directories + monorepo config (`pnpm-workspace.yaml`, `turbo.json`, `nx.json`)
- Build/CI configs: `Makefile`, `.github/workflows/`, `Dockerfile`, `docker-compose.yml`
- Existing docs: `README.md`, `CONTRIBUTING.md`, `docs/`
- Recent commit history (commit message format)
- Any existing `AGENTS.md`, `CLAUDE.md`, `.cursorrules`, `.github/copilot-instructions.md`, `.claude/settings.json` (merge with these instead of duplicating them)

### 2. Identify

- **Exact commands**: read `package.json` scripts, Makefiles, CI configs, READMEs. Capture lint, typecheck, test, dev, and the one command that runs every check. If no single check command exists, propose a `scripts/check.sh` that CI also runs.
- **Domains**: each area an agent would touch separately (frontend, backend, infra, db, mobile).
- **Conventions**: commit format (look at commit history), `.env.example` keys, conditional commands (e.g. "if the Prisma schema changed: `pnpm db:generate`").
- **Easy-to-get-wrong patterns**: multiple ways to do the same thing (which is canonical?), singletons that get duplicated, legacy vs. preferred patterns.
- **Canonical reference files**: the best-written example per pattern (routes, components, data fetching, tests).
- **Hard rules**: anything that would be costly or impossible to undo if broken once (reading secrets, destructive git or database commands, publishing, deploying).

### 3. Ask when it is ambiguous

If you can't tell which pattern is canonical, what the commit format is, whether a domain needs its own guide, or why a rule exists, ask the user with `AskUserQuestion` before generating files. A guessed rule gets followed as if it were true.

### 4. Generate files

Use the structure spec in [references/agent-guide-spec.md](references/agent-guide-spec.md) for section-by-section guidance. Generate:

- `AGENTS.md`: one-line project statement, commands, domain pointers, conventions.
- `.agents/<domain>.md` (one per real domain): the easy-to-get-wrong list first, then layer boundaries, then key patterns with canonical references.
- `CLAUDE.md`: one-line redirect to `AGENTS.md`.
- `.agents/design-decisions.md`: why the guide system is shaped this way, and how to maintain it.

Then list the hard rules from step 2 with a proposed enforcement for each (see the spec). Show the list to the user and add the enforcement only with their approval, since deny rules and hooks change what every session in the repo can do.

### 5. Verify before committing

- Every rule states its reason and what to do instead.
- Every canonical reference path exists (`ls` it). A broken path teaches the agent to distrust the guide.
- Every command is exact, and you ran it.
- No folder tree, no tech-stack summary, no embedded code that could go stale.
- No capitalized emphasis.
- `AGENTS.md` is under about 60 lines.

## Maintenance

A guide is tuned to the model that reads it. When a new model arrives, reread the guide and delete what it no longer needs: a rule added to stop an old model's mistake may now cause a different one. Before adding a rule for a mistake you just saw, check whether a test, lint rule, or hook would catch it every time.

## Reference

Full structural spec with section-by-section templates: [references/agent-guide-spec.md](references/agent-guide-spec.md).
