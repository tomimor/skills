# Agent Guide Spec: Section-by-Section Templates

**Reference material for the `agent-guide-bootstrap` skill.** Consult the templates and rationale below when generating files. The workflow and rules live in [SKILL.md](../SKILL.md); this document is not a standalone prompt.

---

## Architecture

The system uses **progressive disclosure**: a small always-on root file, with deeper context loaded on demand.

```
AGENTS.md                  Always loaded. As short as possible. The shared source of truth.
  ├── .agents/<domain>.md  Loaded on demand when the agent touches that domain.
  ├── .agents/skills/      Loaded on trigger (specific workflows).
  └── .agents/design-decisions.md  Documents the "why" behind this system.

CLAUDE.md                  One-line redirect → AGENTS.md (for Claude Code).
```

**Why `AGENTS.md` as the hub?** Each AI tool has its own config format (`.cursorrules`, `CLAUDE.md`,
`.github/copilot-instructions.md`, etc.). Putting content in tool-specific files means maintaining multiple copies.
The content lives in `AGENTS.md`, and tool-specific files either load it directly or contain a one-line redirect.
One source of truth, no drift.

**What a guide is for.** Current models read the code and infer intent well. A guide holds only what the code does
not show: exact commands, invisible constraints, and conventions with their reasons. A folder tree, a tech-stack
summary, or a generic workflow checklist costs tokens on every turn, goes stale, and tells the model nothing it
would not find or do anyway.

---

## File 1: `AGENTS.md` -- Always-On Context

The root file. It loads into every agent conversation, so every line has to earn its place. Aim for under 60 lines.
It has four sections.

### Section 1: Project statement

One or two sentences: what the project is, and anything about it the code would not reveal (who uses it, what must
keep working).

```markdown
# <Project Name> -- Agent Guide

<One sentence describing the project and what matters most about it>.
```

### Section 2: Commands

Exact shell commands for common operations. Agents guess these wrong without help (`npm run lint` vs
`pnpm biome check --write`). Include only commands agents need:

```markdown
## Commands

- `<full check command>` -- every check CI runs. Run this before saying a change is done.
- `<test command>` -- run tests (how to run a single file: `<example>`)
- `<lint command>` -- lint + format a single file
- `<dev command>` -- start the development environment
```

**Guidelines for commands:**

- Use exact invocations, not descriptions. `pnpm biome check --write path/to/file.ts`, not "run the linter."
- Lead with the one command that runs every check. If the repo has none, propose a `scripts/check.sh` that CI also
  runs, so "passes locally" and "passes in CI" mean the same thing.
- Include filter/scope syntax if the repo uses workspaces (e.g., `pnpm --filter <app> typecheck`).
- Include conditional commands (e.g., "If API routes changed: `pnpm build-api-client`").
- Run each command once before writing it down.

### Section 3: Domain guide pointers

Routing rules that tell the agent which domain guide to read based on the files it is touching. This keeps
`AGENTS.md` small while deeper context loads on demand.

```markdown
## Domain Guides

- Touching `<path pattern>`? Read [<Guide name>](.agents/<guide>.md) first.
- Writing or modifying tests? Read [Testing guidelines](path) first.
```

One pointer per real domain, using path patterns that match what agents see (`apps/frontend/`, `src/api/`).

### Section 4: Conventions

Cross-cutting rules the code does not make obvious. Each one is a plain sentence with its reason.

```markdown
## Conventions

- Commits follow <format>, because <release tooling> reads them.
- An env var change also needs <list of places>, because <what breaks otherwise>.
- <Legacy thing> is still in use by <who> even though nothing here references it, so leave <path> working.
```

**Guidelines for conventions:**

- Write the reason into the sentence. "Use the auth helper in API routes, because it refreshes expired tokens" gets
  applied in API routes. "ALWAYS use the auth helper" gets applied everywhere.
- No capitalized emphasis, and state each rule once.
- Leave out anything a formatter, linter, or type checker enforces. The tool already does it every time.
- Leave out generic advice (plan first, keep diffs small, read similar files). The model does these unprompted.

---

## File 2: Domain Guides -- `.agents/<domain>.md`

Create one domain guide per major area of the codebase (e.g., `frontend.md`, `backend.md`, `infrastructure.md`,
`mobile.md`). Each guide follows the same structure.

### Structure

```markdown
# <Domain> Patterns

Applies to `<path(s)>`.

## Easy to get wrong here

- <Plausible pattern> looks fine but <why it is wrong here>. Use <the right pattern> (canonical example: `<path>`).
- <Legacy pattern> still exists in `<path>`. New code uses <preferred pattern>, because <reason>.

## Layer boundaries

<Which layer owns what, where that is not obvious from the code. One line per layer.>

## <Key Pattern 1>

<One or two sentences, with a canonical reference file>
```

### Guidelines for domain guides

1. **Lead with what is easy to get wrong.** Agents discover the right patterns from existing code. They cannot
   discover which valid-looking patterns this codebase has rejected. Every entry should trace to a real mistake or to
   a pattern that looks correct and is wrong here, and should name the alternative and the reason.

2. **Point to canonical reference files.** "Canonical example: `src/routes/users-routes.ts`". The codebase is always
   up to date, and an embedded example is not.

3. **State responsibility boundaries only where they are not obvious.** "Routes define schemas and return responses;
   business logic lives in services, so it can be tested without HTTP."

4. **Document preferred vs. legacy patterns.** If the codebase has two ways of doing something, say which is for new
   code and why the other is still there.

### How to find the easy-to-get-wrong patterns

Explore the codebase and look for:

- Multiple ways to do the same thing (API clients, state management, styling approaches). Find out which is canonical.
- Singletons that agents might duplicate (HTTP clients, database connections, auth instances).
- Import path conventions that have a "wrong but works" alternative.
- Framework features the project has decided against (e.g., Options API in a Composition API codebase).
- Auth/security patterns that have to go through one place.
- Design-token systems where inventing a new token breaks consistency.

---

## File 3: `CLAUDE.md` -- Tool Redirect

A one-line file for Claude Code support:

```markdown
# <Project Name>

Read AGENTS.md for project commands, conventions, and domain guides.
```

---

## File 4: `.agents/design-decisions.md` -- Rationale

Documents why the guide system is structured this way, for maintainers and for agents that need to understand it.
Generate it from these principles, adapted to the repo:

### Design principles

1. **Progressive disclosure.** `AGENTS.md` is always loaded and stays short. Domain guides and skills load only when
   needed.

2. **Single source of truth.** All agent guidance lives in `AGENTS.md` + `.agents/`. Tool-specific files (CLAUDE.md,
   .cursorrules, etc.) are thin redirects.

3. **Only what the code does not show.** No folder trees, stack summaries, or generic workflow advice.

4. **Reasons over emphasis.** Each rule is a plain sentence that says why it exists, so the agent applies it where it
   was meant.

5. **Canonical references.** Point to real files instead of embedding examples.

6. **Enforcement lives outside the prose.** A rule that cannot be broken is a deny rule, hook, lint rule, or CI
   check. The guide keeps one sentence explaining it.

### Maintenance protocol

```markdown
## Maintenance

- **New convention** → add it, with its reason, to the relevant domain guide (to `AGENTS.md` only if cross-cutting)
- **Agent mistake observed** → first ask whether a test, lint rule, or hook would catch it every time. If not, add an
  easy-to-get-wrong entry with the reason
- **New model** → reread the guides and delete rules it no longer needs
- **New skill** → create `SKILL.md` in `.agents/skills/<name>/`
- **New AI tool support** → create an entry-point file redirecting to `AGENTS.md`
```

---

## Hard rules: propose enforcement

A guide is a request, and the model can get a request wrong. For each rule the repo cannot afford to have broken
once, ask: **if the agent gets this wrong one time, can it be taken back?** Wrong code can be reverted, so it stays a
sentence in the guide. Discarded uncommitted work, a leaked secret, or a publish cannot, so it gets enforced.

| The rule is about | Enforce with | Example |
|-------------------|--------------|---------|
| Reading secrets | Permission deny rule | `Read(/.env)` in `.claude/settings.json` |
| Destructive or irreversible commands | Permission deny rule | `Bash(git reset --hard*)`, `Bash(npm publish *)` |
| Checks that have to pass before finishing | Stop hook + the same script in CI | `scripts/check.sh` |
| Formatting, imports, naming | Linter or formatter | existing config, or a new lint rule |
| Who may change what | CODEOWNERS + branch protection | `/.github/`, `/scripts/check.sh` |

Present these as a list for the user to approve. Deny rules and hooks change what every session in the repo can do,
so the user decides which to adopt. For each adopted rule, keep one plain sentence in the guide so the agent
understands why a command was refused.

Deny rules match command text only, so they are a guard against mistakes, not a security boundary.

---

## Optional: Skills -- `.agents/skills/<name>/SKILL.md`

Skills hold real procedures: repetitive workflows where the order of steps matters (PR descriptions, issue creation,
releases, security scans). Create them only where the repo has such workflows. Each skill follows this structure:

```markdown
---
name: <skill-name>
description: <what it does, and when to use it>
---

# <Skill Name>

## Rules

- Show the user <the draft / the plan> and wait for approval before <action that is public or hard to undo>,
  because <who it affects>.
- <Other constraint, with its reason.>

## Steps

1. <Step with exact shell command>
2. <Step with exact shell command>
   - If <error condition>: <recovery action>
3. <Confirm with the user before proceeding>
4. <Final step>
```

**Two gates worth writing into a skill:**

- _Ask when ambiguous._ "If the request is vague, ask before drafting, because a guess sends the work in the wrong
  direction."
- _Confirm before the irreversible step._ "Show the full draft and wait for approval before posting, because it is
  public the moment it is sent."

---

## Step-by-Step Instructions

When generating the agent guide system for a repo:

1. **Explore the repository.** Top-level directories, apps, packages, and key config files (package.json, tsconfig,
   Dockerfile, docker-compose, CI configs).

2. **Discover commands.** Read package.json scripts, Makefiles, CI configs, and READMEs to find the exact lint, test,
   build, dev, and full-check commands. Run them.

3. **Identify conventions and their reasons.** Commit history for message format, `.env.example` files, release
   tooling. Where the reason for a convention is not discoverable, ask.

4. **Find the easy-to-get-wrong patterns.** Multiple approaches to the same problem, singletons, import conventions,
   auth/security paths.

5. **Identify canonical reference files.** For each pattern, the best-written example to point to.

6. **List the hard rules** and a proposed enforcement for each.

7. **Generate the files:**
   - `AGENTS.md` (short, cross-cutting)
   - `.agents/<domain>.md` (one per real domain, easy-to-get-wrong list first)
   - `CLAUDE.md` (one-line redirect)
   - `.agents/design-decisions.md` (rationale)

8. **Verify the output:**
   - Every rule states its reason and the alternative.
   - All canonical reference paths exist.
   - Commands are exact, and were run.
   - No folder tree, stack summary, embedded code, or capitalized emphasis.
   - `AGENTS.md` is under about 60 lines.

---

## Reference: What Good Looks Like

A well-structured `AGENTS.md` for a TypeScript monorepo:

    # MyProject -- Agent Guide

    MyProject is a SaaS platform for team collaboration. Paying teams depend on
    the API staying backward compatible.

    ## Commands

    - `pnpm check` -- lint + typecheck + test everything. CI runs the same command.
    - `pnpm test --filter <app>` -- test a single app
    - `pnpm lint --filter <app>` -- lint a single app
    - `pnpm dev` -- start all apps + deps
    - `pnpm db:generate` -- regenerate the Prisma client after a schema change

    ## Domain Guides

    - Touching `apps/web/` or `packages/ui/`? Read [Frontend patterns](.agents/frontend.md) first.
    - Touching `apps/api/`? Read [Backend patterns](.agents/backend.md) first.
    - Touching `packages/db/`? Read [Database patterns](.agents/database.md) first.
    - Writing tests? Read [Testing guidelines](TESTING.md) first.

    ## Conventions

    - Commits use conventional commits (`feat:`, `fix:`, `chore:`), because semantic-release builds the changelog from them.
    - An env var change also needs `.env.example`, `docker-compose.yml`, and `infra/`, or staging deploys fail.
    - Check `packages/` for an existing helper before adding a dependency, because each new one is reviewed for licensing.
    - The v1 billing webhook in `apps/api/legacy/` has no callers in this repo, but two enterprise customers still
      post to it. Leave it working.
    - Migrations are applied by the release pipeline. `pnpm db:migrate` against production is blocked by a deny rule.
