<div align="center">

# 🧠 skills

[![Skills](https://img.shields.io/badge/skills-74-1f6feb?style=flat-square)](#skills)
[![Install](https://img.shields.io/badge/install-one%20command-22c55e?style=flat-square)](#install)

</div>

Agent skills library. Third-party packs are vendored as git submodules that I can easily update. 

## Quick start

```bash
# Install everything
curl -fsSL https://raw.githubusercontent.com/tomimor/skills/main/install.sh | bash -s -- --all

# …or just grab one
curl -fsSL https://raw.githubusercontent.com/tomimor/skills/main/install.sh | bash -s -- --skill pr-dashboard
```

## Why this exists

- **No drift across tools.** Both editors point at this repo's `skills/` directory, so editing once updates both. No copy-pasting.
- **Own and borrowed, together.** Vendor packs are tracked as submodules and refresh with `./install.sh --update-vendor`.
- **One hub.** Author, curate, update, and sync to a new machine from one version-controlled place.

## How it works

Both editors discover skills from a single directory. Own skills live as regular folders under `skills/`. Vendor skills are symlinks pointing into git submodules under `vendor/`.

```mermaid
graph LR
    CursorSkills["~/.cursor/skills"] -->|symlink| SkillsDir["skills/skills/"]
    ClaudeSkills["~/.claude/skills"] -->|symlink| SkillsDir
    SkillsDir --> OwnSkills["Own skills<br/>(directories)"]
    SkillsDir --> VendorLinks["Vendor symlinks"]
    VendorLinks -->|symlink| VendorDir["vendor/&lt;name&gt;/<br/>(submodule)"]
```

Every skill, mine or third-party, is discoverable from one `skills/` directory. Any folder (or symlink) in there with a `SKILL.md` is automatically live in both agents.

## Skills

> **Legend:** 🟦 own skill · 🟧 vendor skill (git submodule)

### 🐙 GitHub & Git

| Skill | What it does |
|-------|--------------|
| 🟦 [pr-dashboard](skills/pr-dashboard/SKILL.md) | Status overview of all your open PRs: title, reviews, CI, open comments, and a recommended next step per PR. |
| 🟦 [miguel-review](skills/miguel-review/SKILL.md) | Opinionated diff review biased toward minimal diffs and deletions, with zero tolerance for dead code or premature abstractions. |
| 🟦 [review-pr](skills/review-pr/SKILL.md) | Senior-level review of a teammate's PR: a short list of high-signal comments to paste into GitHub. Drops nitpicks; never auto-posts. |
| 🟦 [verify-pr](skills/verify-pr/SKILL.md) | Three-phase PR verification: code review (via `miguel-review`), test plan with gap analysis, and upstream-assumption validation. |
| 🟦 [gh-pr-comment-assistant](skills/gh-pr-comment-assistant/SKILL.md) | Fetch the latest PR review comments, group and prioritize them, summarize each reviewer's ask, and plan the fixes. |
| 🟦 [gh-pr-description-updater](skills/gh-pr-description-updater/SKILL.md) | Read or rewrite a PR description following the repo's template. Enforces brevity and template compliance. |
| 🟦 [gh-pr-list](skills/gh-pr-list/SKILL.md) | A short, copy-paste Slack message of your open PRs, split into "Ready for review" and "Drafts." |
| 🟦 [gh-issue-creator](skills/gh-issue-creator/SKILL.md) | Create a well-labeled GitHub issue from a bug, feature, or tech-debt template. Fetches labels dynamically. |
| 🟦 [gh-issue-triage](skills/gh-issue-triage/SKILL.md) | Score open, unassigned issues against an AI-readiness rubric and return the top 3 with a ready-to-paste kickoff prompt each. |
| 🟦 [git-worktrees](skills/git-worktrees/SKILL.md) | Give every agent conversation its own branch in its own directory, so parallel chats stop clobbering each other. |
| 🟦 [update-branch](skills/update-branch/SKILL.md) | Pull the latest from main and merge it into the current working branch. |
| 🟦 [save-and-archive](skills/save-and-archive/SKILL.md) | Land a worktree onto main in solo projects: auto-commit, sync, resolve conflicts, fast-forward, push, and remove the worktree. |

### 🔍 Debugging & QA

| Skill | What it does |
|-------|--------------|
| 🟦 [verification-before-completion](skills/verification-before-completion/SKILL.md) | A gate that blocks "done" claims without fresh, executed proof. Adapted from [obra/superpowers](https://github.com/obra/superpowers). |
| 🟦 [qa-manual](skills/qa-manual/SKILL.md) | Drive a web feature through Chrome MCP across the happy path + 2–3 edge cases, capturing screenshots, console errors, and network failures. |
| 🟦 [investigate](skills/investigate/SKILL.md) | Root-cause debugging under the Iron Law: no fix without a confirmed cause. Five phases, 3-strike escalation. Adapted from [gstack](https://github.com/garrytan/gstack). |
| 🟦 [benchmark](skills/benchmark/SKILL.md) | Performance-regression detection for web pages: capture baselines, compare runs, flag regressions. Adapted from [gstack](https://github.com/garrytan/gstack). |
| 🟦 [blazing-fast-web](skills/blazing-fast-web/SKILL.md) | Make a web app measurably faster on five fronts: unnecessary re-renders, bundle size (lazy loading), requests and caching, slow queries and N+1, and images/fonts/scripts. Measures before and after every change (Chrome DevTools, Playwright, and Sentry MCPs, or its bundled page/endpoint measurement scripts), keeps only what the numbers prove, and stops once the goals are met. |
| 🟦 [agent-guide-bootstrap](skills/agent-guide-bootstrap/SKILL.md) | Bootstrap a full `AGENTS.md` + `.agents/` guide system using progressive disclosure. |

### 🎨 Frontend & design

| Skill | What it does |
|-------|--------------|
| 🟦 [ui-review](skills/ui-review/SKILL.md) | Parallel frontend review across typography, layout, accessibility, responsiveness, copy, and polish. Prioritized small fixes, never rewrites. Polish pass includes a CSS-details checklist (concentric radius, tabular-nums, text-wrap, font smoothing, image outlines) adapted from [make-interfaces-feel-better](https://github.com/jakubkrehel/make-interfaces-feel-better). |
| 🟦 [grid-review](skills/grid-review/SKILL.md) | Read-only audit of a page's layout grid: column adherence, baseline rhythm, optical alignment, then a critique. Adapted from [hyperagent-public-skills](https://github.com/alexmcdonnell-airtable/hyperagent-public-skills). |
| 🟧 [impeccable](skills/impeccable/SKILL.md) | Design, critique, polish, and animate frontend interfaces. 24 internal commands (`shape`, `audit`, `critique`, `animate`, `polish`, `live`, `generate`, …; `craft` is now a deprecated alias). Its `impeccable context` launcher downloads a self-contained binary on first run, no Node required. v4.12.1, from [pbakaus/impeccable](https://github.com/pbakaus/impeccable). |
| 🟧 [review-animations](skills/review-animations/SKILL.md) | Review animation and motion code against a high craft bar: justified motion, responsive easing, sub-300ms UI, correct `transform-origin`, interruptibility, GPU-only props, reduced-motion. Emits a Before/After/Why table and a Block/Approve verdict. From [emilkowalski/skill](https://github.com/emilkowalski/skill). |
| 🟦 [share-ready](skills/share-ready/SKILL.md) | Audit + fully configure how a site looks when shared (Open Graph, Twitter/X cards, per-platform quirks) and in the browser (title, favicons, theme-color, web manifest). Detects the framework, infers brand values from the repo, generates missing assets (favicon set, 1200×630 og:image), and verifies everything end-to-end with a local script. |
| 🟦 [seo-geo-audit](skills/seo-geo-audit/SKILL.md) | Technical SEO/GEO audit + fixes for a site: crawlability, sitemaps, robots.txt + AI crawler policy (GPTBot, ClaudeBot, PerplexityBot…), canonicals, structured data, rendering strategy, hreflang, CWV basics, and search-engine verification. Ships a dependency-free live-site auditor script and a verified-vs-folklore GEO reference. |
| 🟦 [footer-design](skills/footer-design/SKILL.md) | Pick a footer to replicate from [footer.design](https://www.footer.design), then rebuild it. Ships an index of all ~780 footers, each described from its screenshots: layout pattern (giant-wordmark, link-columns…), theme and measured palette, link count and groups, height, rebuild effort, content (opening hours, newsletter, address, payment icons, language switcher…) and link labels. Search uses hard filters for requirements and weighted soft filters for vibe; finalists go into numbered contact sheets and an HTML gallery. For the rebuild, a Playwright inspector measures the live footer (grid, rules, type, artwork, animation-aware) and `compare` puts the result next to the source. Ships 4 eval cases in `evals/`: 30/30 checks pass with the skill vs 22/30 without, in less than half the time. |
| 🟧 [emil-design-eng](skills/emil-design-eng/SKILL.md) | Build-time companion to `review-animations`: Emil Kowalski's design-engineering playbook for crafting interfaces that feel right (animation decision framework, component building, transforms, gestures, performance, a11y). From [emilkowalski/skill](https://github.com/emilkowalski/skill). |
| 🟧 [animation-vocabulary](skills/animation-vocabulary/SKILL.md) | Reverse-lookup glossary that turns a vague description of a motion effect into its exact term ("the bouncy thing when a popover opens" → Pop in; "the iOS rubber-band scroll" → Rubber-banding). For naming an effect, not designing or building one. From [emilkowalski/skill](https://github.com/emilkowalski/skill). |
| 🟧 [apple-design](skills/apple-design/SKILL.md) | Apple's approach to interface design and fluid, physical motion, translated for the web: gesture-driven UI, spring animations, drag/swipe/sheet interactions, momentum and interruptible transitions, translucent materials and depth, typography, reduced-motion, and the design foundations behind Apple-style interfaces. From [emilkowalski/skill](https://github.com/emilkowalski/skill). |
| 🟧 [state-machine](skills/state-machine/SKILL.md) | Workbench for one component: renders it in every state its code can reach (loading, empty, error, plan tier, role, flags…) on a throwaway route with realistic mock data and a keyboard-driven state switcher, without editing the component. User-invoked (`/state-machine`). From [jakubkrehel/skills](https://github.com/jakubkrehel/skills). |
| 🟧 [break](skills/break/SKILL.md) | Stress-tests one component: renders it under every worst-case scenario that can reach it (long text, huge lists, narrow containers…) side by side on a temporary page and marks what visibly breaks. User-invoked (`/break`). From [jakubkrehel/skills](https://github.com/jakubkrehel/skills). |
| 🟧 [variant](skills/variant/SKILL.md) | Builds three deliberately different versions of a component (structure, density, emphasis, type or voice) behind a picker in the real page so you can flip between them and choose. User-invoked (`/variant`). From [jakubkrehel/skills](https://github.com/jakubkrehel/skills). |
| 🟧 [anatomy](skills/anatomy/SKILL.md) | Explains a technical idea as an invented physical machine, drawn as a detailed, interactive isometric SVG figure with optional WebGL shaders (fire, water, light) and a beta 3D mode. Heavy: a figure takes 30–90 min, a hero 2–4 h. Needs Node 20.10+ and Chrome. From [wheresryan22/anatomy](https://github.com/wheresryan22/anatomy). |
| 🟧 [modern-web-guidance](skills/modern-web-guidance/SKILL.md) | Looks up Chrome's [Modern Web Guidance](https://developer.chrome.com/docs/modern-web-guidance) for a UI task (`npx modern-web-guidance` search and retrieve, with Baseline data), applies it, then checks the built page in a real browser with the `agent-browser` CLI: layout shift (CLS before and after), reduced motion, light/dark color scheme, and dialog focus and inertness. Reports one row per rule with recorded evidence; a rule with no browser check stays unverified. Needs the `agent-browser` CLI, Node, and `ffmpeg` for recordings. v0.45.0, from [vercel-labs/agent-browser](https://github.com/vercel-labs/agent-browser). |

### 💡 Product, thinking & writing

| Skill | What it does |
|-------|--------------|
| 🟦 [office-hours](skills/office-hours/SKILL.md) | YC-style premise interrogation: six forcing questions, alternative approaches, and a written assignment. Never writes code. Adapted from [gstack](https://github.com/garrytan/gstack). |
| 🟦 [grill-me](skills/grill-me/SKILL.md) | Interview you about a plan, one decision at a time, resolving the decision tree into an assumptions ledger. |
| 🟦 [whats-missing](skills/whats-missing/SKILL.md) | Surface the single most important blindspot in a plan, with an observable signal and a cheap test. |
| 🟦 [writing-voice](skills/writing-voice/SKILL.md) | Write in a direct, personal, sensory style. Bans AI-giveaway phrases, with per-platform guidance (LinkedIn, X, blog, email). |
| 🟦 [writing-google-style](skills/writing-google-style/SKILL.md) | Write and review developer docs in [Google style](https://developers.google.com/style): second person, active voice, timeless wording, Google's word list, plus a fence-aware scanner that flags mechanical violations without tripping on code samples. |
| 🟦 [governance-message](skills/governance-message/SKILL.md) | Turn a governance proposal URL (forum, Tally, Snapshot) into a Slack-ready summary with stance, risk, and PRO/CON. |
| 🟦 [teach](skills/teach/SKILL.md) | Teach a concept across sessions using the current directory as a stateful workspace. Adapted from [mattpocock/skills](https://github.com/mattpocock/skills). |

### 🔁 Loops

Skills that run in iterations with explicit terminal states, designed to drive a repo toward a verified goal (or to re-run on a schedule) instead of doing a one-shot task.

| Skill | What it does |
|-------|--------------|
| 🟦 [loop-cve-audit](skills/loop-cve-audit/SKILL.md) | Iterative dependency-CVE remediation: scan with advisory tooling, prove reachability with call-path evidence, fix the highest-risk finding with the smallest credible change, re-verify, repeat. Ends CLEAN, ASSESSED (evidence + approved risk decisions), or BLOCKED. |
| 🟦 [loop-react-doctor](skills/loop-react-doctor/SKILL.md) | Drive every React app to a [react-doctor](https://www.npmjs.com/package/react-doctor) 100/100 (latest at run start, pinned within the run), one root cause per iteration with tiered verification. Never silences findings; ends PERFECT, JUSTIFIED (user-approved exceptions), STALLED, or BLOCKED. |

### 🧰 Authoring, planning & more

| Skill | What it does |
|-------|--------------|
| 🟦 [create-skill](skills/create-skill/SKILL.md) | Author or audit agent skills: gather requirements, write `SKILL.md`, structure supporting files, verify quality. |
| 🟦 [improve-prompt](skills/improve-prompt/SKILL.md) | Critique and rewrite a prompt using best practices, returning a short critique plus a drop-in rewrite. |
| 🟦 [meta-ads-bulk-creator](skills/meta-ads-bulk-creator/SKILL.md) | Build Meta Ads Manager bulk-import files from a YAML brief, validated against Meta's enums and limits. |
| 🟧 [improve](skills/improve/SKILL.md) | An advisor, never an implementer: audit a codebase, rank findings by leverage, and write executable plans for a cheaper model to run. v1.0.0, from [shadcn/improve](https://github.com/shadcn/improve). |
| 🟧 [remotion-best-practices](skills/remotion-best-practices/SKILL.md) | Router for all [Remotion](https://github.com/remotion-dev/skills) skills (programmatic video creation in React): create, markup, elements, maps, captions, render, studio, SaaS, interactivity, docs, upgrade, multimedia, license. Upstream split the old `remotion` skill into this router plus per-topic skills; only the router is linked here since it bundles the rest. |
| 🟧 [snapcn](skills/snapcn/SKILL.md) | Build Remotion videos from [snapcn](https://snapcn.dev): 100+ shadcn-registry components (text reveals, captions, device mockups, AI-chat sequences, logo stings, full scenes) installed as code you own. Catalog, props, durations, and motion rules. Needs a Remotion project with `components.json`. From [snapcndev/snapcn](https://github.com/snapcndev/snapcn). |
| 🟧 [remotion-product-demo](skills/remotion-product-demo/SKILL.md) | Turn a screen recording or screenshots into a 20–45s product demo in Remotion, using snapcn's camera push-ins, cursor clicks, device frames, and typing terminals. From [snapcndev/snapcn](https://github.com/snapcndev/snapcn). |
| 🟧 [remotion-launch-video](skills/remotion-launch-video/SKILL.md) | Turn a launch brief into a 15–30s launch film in Remotion: storyboard, install snapcn scenes, compose, render-audit, ship. From [snapcndev/snapcn](https://github.com/snapcndev/snapcn). |

### ☁️ Cloudflare

All from [cloudflare/skills](https://github.com/cloudflare/skills). Most bias toward retrieving current Cloudflare docs over pre-trained knowledge.

| Skill | What it does |
|-------|--------------|
| 🟧 [cloudflare](skills/cloudflare/SKILL.md) | Entry point: pick the right Cloudflare products for an app, API, agent, storage, networking, or security need, then route to the matching skill or docs. |
| 🟧 [workers-best-practices](skills/workers-best-practices/SKILL.md) | Write, review, and configure Workers against production best practices. |
| 🟧 [workers-development](skills/workers-development/SKILL.md) | Run, inspect, and debug Workers in local development with `cf dev`, `wrangler dev`, or the Cloudflare Vite plugin, using Local Explorer to read and seed binding data and query local traces and logs. Routes production debugging to Workers observability. |
| 🟧 [workers-profiling](skills/workers-profiling/SKILL.md) | Profile or debug CPU usage and memory allocation in deployed Workers and Durable Objects, then use the findings to optimize code. |
| 🟧 [wrangler](skills/wrangler/SKILL.md) | Run or troubleshoot Wrangler commands and configure Worker projects for local dev, deploys, and resource management. |
| 🟧 [cf-cli](skills/cf-cli/SKILL.md) | Find and run commands with Cloudflare's official `cf` CLI (beta): sign-in and profiles, deploys, DNS, D1, KV, R2, and choosing between `cf` and Wrangler. |
| 🟧 [cloudflare-app-bootstrap](skills/cloudflare-app-bootstrap/SKILL.md) | Get an existing Workers app to a working local request: connect its bindings, secrets, and initial data, then verify real application behavior. |
| 🟧 [durable-objects](skills/durable-objects/SKILL.md) | Build, debug, or review Durable Objects for persistent state and coordination. |
| 🟧 [agents-sdk](skills/agents-sdk/SKILL.md) | Build, debug, or review apps on the Cloudflare Agents SDK (`agents` package). |
| 🟧 [sandbox-stable](skills/sandbox-stable/SKILL.md) | Build or maintain Sandbox apps on the stable `@cloudflare/sandbox`. |
| 🟧 [sandbox-next](skills/sandbox-next/SKILL.md) | Build or maintain Sandbox apps on `@cloudflare/sandbox@next` (SDK 1.0 preview). |
| 🟧 [sandbox-migrate-to-next](skills/sandbox-migrate-to-next/SKILL.md) | Migrate a Sandbox app from stable to `@cloudflare/sandbox@next`. |
| 🟧 [frameworks-on-cloudflare](skills/frameworks-on-cloudflare/SKILL.md) | Build, migrate, and deploy framework apps on Workers: Astro, SvelteKit, React Router, TanStack Start, Nuxt, Hono, or a React or Vue SPA. |
| 🟧 [nextjs-on-cloudflare](skills/nextjs-on-cloudflare/SKILL.md) | Build, migrate, and deploy Next.js apps on Workers with vinext, or choose between vinext and OpenNext. |
| 🟧 [cloudflare-email-service](skills/cloudflare-email-service/SKILL.md) | Implement or troubleshoot Email Sending and Email Routing, including deliverability setup. |
| 🟧 [basin](skills/basin/SKILL.md) | Build and troubleshoot Basin analytics workflows: stream data into R2 Iceberg tables with Basin Pipelines, manage Basin Catalog, and query with Basin SQL. |
| 🟧 [k2](skills/k2/SKILL.md) | Build and troubleshoot K2 Streams durable logs: stream setup, producing from Workers or HTTP, retention, and consuming through subscriptions. |
| 🟧 [artifacts](skills/artifacts/SKILL.md) | Build, debug, or review code that uses Cloudflare Artifacts (Git-compatible versioned storage) from Workers, the REST API, or Git clients: the `env.ARTIFACTS` binding, creating, forking, or importing repositories, repo-scoped tokens, and pushing commits from a Worker. |
| 🟧 [flagship](skills/flagship/SKILL.md) | Build, debug, or review code that uses Flagship feature flags from Workers, OpenFeature SDKs, the evaluation API, or Wrangler: targeting rules, percentage rollouts and A/B splits, kill switches, and local flag stores. |
| 🟧 [turnstile-spin](skills/turnstile-spin/SKILL.md) | Set up, repair, or migrate to Turnstile bot verification end to end, including server-side Siteverify. |
| 🟧 [web-perf](skills/web-perf/SKILL.md) | Audit and optimize loading and interaction performance, Core Web Vitals, and Lighthouse scores. |
| 🟧 [cloudflare-one](skills/cloudflare-one/SKILL.md) | Design, configure, troubleshoot, or review Cloudflare One Zero Trust / SASE deployments. |
| 🟧 [cloudflare-one-migrations](skills/cloudflare-one-migrations/SKILL.md) | Plan migrations from VPN, SWG, or SASE platforms to Cloudflare One: policy mapping, parity gaps, rollout. |
| 🟧 [gateway-workers](skills/gateway-workers/SKILL.md) | Build, debug, or review Workers invoked by the Forward action in Gateway HTTP policies, including the `GatewayMiddleware` entrypoint, Gateway types, context, and continuation. |

## Vendor skills

Vendor skills are third-party packs tracked as git submodules under `vendor/` and linked into `skills/` so agents discover them alongside your own.

| Vendor | Source | Version | Linked skills |
|--------|--------|---------|---------------|
| Impeccable | [pbakaus/impeccable](https://github.com/pbakaus/impeccable) | v4.12.1 (2026-12-01) | `impeccable` |
| improve | [shadcn/improve](https://github.com/shadcn/improve) | v1.0.0 | `improve` |
| Remotion | [remotion-dev/skills](https://github.com/remotion-dev/skills) | v4.0.548 (2026-11-30) | `remotion-best-practices` (router that bundles the 13 per-topic skills) |
| Emil Kowalski | [emilkowalski/skill](https://github.com/emilkowalski/skill) | main (2026-11-29) | `review-animations`, `emil-design-eng`, `animation-vocabulary`, `apple-design`. Upstream also ships `animate`, `animate-expo`, `improve-animations`, `find-animation-opportunities`, `prototype`, `pick-ui-library`, `mobile-native`, `ask-sonner`, `write-swift`, `animation-performance`, `ask-emil`, `break-ui`, `choreograph`, `gestures`, `learn-taste`, `remove-animations`; add any of them to the `emil` entry in `VENDOR_SKILLS` to link it |
| Cloudflare | [cloudflare/skills](https://github.com/cloudflare/skills) | v1.0.4 (2026-11-24) | All 24 skills (see [☁️ Cloudflare](#️-cloudflare)) |
| Jakub Krehel | [jakubkrehel/skills](https://github.com/jakubkrehel/skills) | v1.23.0 (2026-11-18) | `state-machine`, `break`, `variant`. Upstream also ships `better-interface`, `better-ui`, `better-typography`, `better-colors`, `better-accessibility`, `better-layout`, `better-writing`, `interface-review`, `explain-interface`, `build-design`, `better-motion`, `afk`, `upskill`; add any of them to the `jakubkrehel` entry in `VENDOR_SKILLS` to link it |
| Anatomy | [wheresryan22/anatomy](https://github.com/wheresryan22/anatomy) | main (2026-10-18) | `anatomy` (the repo root is the skill, so its entry uses `.` as the skills path) |
| snapcn | [snapcndev/snapcn](https://github.com/snapcndev/snapcn) | v1.0.0 (2026-12-01) | `snapcn`, `remotion-product-demo`, `remotion-launch-video`. Upstream also ships `remotion-motion-graphics`, `remotion-logo-animation`, `remotion-explainer-video`, `remotion-kinetic-typography`; add any of them to the `snapcn` entry in `VENDOR_SKILLS` to link it |
| agent-browser | [vercel-labs/agent-browser](https://github.com/vercel-labs/agent-browser) | main (2026-11-30) | `modern-web-guidance`, pinned from `skill-data/` (the directory the CLI serves skills from). The `agent-browser` stub under upstream's `skills/` is deliberately not linked: its description tells agents to prefer agent-browser over every other browser tool. `skill-data/` also ships `core`, `dogfood`, `electron`, `slack`, `derive-client`, `webmcp-gen`, `vercel`, `vercel-sandbox`, `agentcore`; add any of them to the `agent-browser` entry in `VENDOR_SKILLS` to link it |

**Keep a clone up to date with one command:**

```bash
./install.sh --self   # once: links the repo into ~/.cursor and ~/.claude and adds a `skills` command to your PATH
skills update         # from any folder: git pull, update the vendor packs, re-link every skill
```

`skills` is this same script, so `skills` alone opens the menu and every flag below works with it too.

**Update all vendors to their latest upstream:**

```bash
./install.sh --update-vendor
```

Pass names to update only some of them, e.g. `./install.sh --update-vendor impeccable cloudflare`.

The command prints one line per vendor (old → new version and commit count), notes skills that upstream added or
that are left dangling, stages the new submodule pointers, and ends with a prompt to paste into a coding agent that
finishes the job (README versions, catalogs, commit). On a terminal the prompt is also copied to the clipboard. A
vendor that fails to update is reported with git's error and does not stop the others.

<details>
<summary><strong>Add a new vendor</strong></summary>

1. Add the submodule:
   ```bash
   git submodule add https://github.com/<owner>/<repo> vendor/<name>
   ```
2. Add an entry to the `VENDOR_SKILLS` array in `install.sh`:
   ```bash
   VENDOR_SKILLS=(
     "impeccable:pbakaus/impeccable:.claude/skills"
     "<name>:<owner>/<repo>:<path-to-skills-dir>"
     # Optional 4th field pins which skills to link (comma-separated; omit to link them all):
     "emil:emilkowalski/skill:skills:review-animations,emil-design-eng"
   )
   ```
3. Create the symlinks:
   ```bash
   for skill_dir in vendor/<name>/<path-to-skills>/*/ ; do
     ln -sf "../vendor/<name>/<path-to-skills>/$(basename "$skill_dir")" "skills/$(basename "$skill_dir")"
   done
   ```

</details>

## Install

```bash
# All skills (non-interactive)
curl -fsSL https://raw.githubusercontent.com/tomimor/skills/main/install.sh | bash -s -- --all

# A single skill
curl -fsSL https://raw.githubusercontent.com/tomimor/skills/main/install.sh | bash -s -- --skill pr-dashboard
```

Running `install.sh` with no flags is interactive. Inside a clone it opens a menu (install, update, check
catalogs); from the `curl` one-liner it goes straight to picking skills. Move with the arrow keys,
toggle with space, confirm with enter. Piped or CI runs print plain text with no colors or prompts beyond the flags
you pass.

**Manual install.** Copy any skill directory into your platform's skills folder:

```bash
cp -r skills/pr-dashboard ~/.cursor/skills/    # Cursor
cp -r skills/pr-dashboard ~/.claude/skills/     # Claude Code
```

### Flags

| Flag | Description |
|------|-------------|
| `--all` | Install all skills (non-interactive) |
| `--skill <name>` | Install a single skill by name |
| `--target <dir>` | Override the install directory |
| `--force` | Overwrite existing skills without confirming |
| `--symlink` | Symlink skills into the target instead of copying (live edits) |
| `--self` | Wire this repo into your own `~/.cursor` and `~/.claude` with edit-once symlinks |
| `--check` | Validate frontmatter, `SKILLS`-array sync, and that `README.md` and `index.html` list every skill with the right count, then exit (used in CI) |
| `update` | Pull this repo, update the vendor packs, and re-link every skill into `~/.cursor` and `~/.claude`. Once `--self` has run it works from any folder as `skills update` |
| `--update-vendor [name...]` | Update vendor submodules to their latest upstream (all, or only the named ones), re-link their skills, stage the new pointers, and report what changed |

## Platform compatibility

Skills use the same `SKILL.md` format everywhere. The only difference is where they live on disk:

| Platform | Install path |
|----------|--------------|
| Cursor | `~/.cursor/skills/<skill-name>/` |
| Claude Code | `~/.claude/skills/<skill-name>/` |

Most GitHub-related skills need the [GitHub CLI](https://cli.github.com/) (`gh`). `writing-voice`, `writing-google-style`, `teach`, and `remotion-best-practices` have no extra requirements. `writing-google-style` ships a scanner script, but it needs only `bash` and `awk`. `impeccable` downloads its self-contained launcher binary once on first run (no Node or other runtime needed). `modern-web-guidance` needs the [agent-browser](https://github.com/vercel-labs/agent-browser) CLI (`npm i -g agent-browser && agent-browser install`, which downloads Chrome), Node for `npx modern-web-guidance`, and `ffmpeg` for its recordings.

## License

[MIT](LICENSE) · built by [@tomimor](https://github.com/tomimor)
