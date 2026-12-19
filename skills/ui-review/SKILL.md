---
name: ui-review
description: >-
  Orchestrates a comprehensive frontend UI review by running parallel analysis across typography,
  layout, accessibility, responsiveness, copy, visual polish, and design critique. Uses browser
  inspection for visual context. Produces a prioritized plan of small, concrete fixes -- never
  rewrites. Use when the user mentions UI review, frontend review, page review, design review,
  visual review, audit my page, or review my UI.
---

# UI Review

Comprehensive frontend review that orchestrates 7 Impeccable analysis dimensions via parallel
subagents. Produces a plan artifact with explicit, ready-to-apply recommendations.

The dimensions are the [Impeccable](https://github.com/pbakaus/impeccable) skill's criteria, not this
skill's. Impeccable is installed next to this skill, so its files are at `../impeccable/` relative to
this skill's folder (called `{IMPECCABLE}` below). If it is not installed, say so and stop.

## Rules

1. **Recommendations are the deliverable.** The subagents produce concrete fixes (exact code changes). Present those directly -- users apply them, they don't re-run the skills.
2. **Small changes only.** Every recommendation is a targeted edit: a CSS value, a token swap, a copy string, a missing attribute. Structural rewrites, component replacements, and architectural changes are out of scope, because this review is meant to be applied in one sitting.
3. **Report, don't fix.** Present the full review, and apply changes only once the user says which ones.
4. **Browser-first.** Inspect the live page in a real browser before analysis, with whichever browser tool the agent has. Source alone doesn't show what actually renders.

## Phase 0: Context Gathering

### Design Context

Check for design context in this order:
1. Current instructions -- if a **Design Context** section is loaded, proceed.
2. `PRODUCT.md` and `DESIGN.md` in the project root (Impeccable's context files; older projects have `.impeccable.md`) -- read what exists. If it has context, proceed.
3. None exists -- run Impeccable's `init` command (`{IMPECCABLE}/reference/init.md`) before continuing.

### User Input

Use the agent's question tool (`AskUserQuestion` in Claude Code, `AskQuestion` in Cursor) to gather:

```
Questions:
1. "What is the URL of the page to review?" (free text or provide the current URL)
2. "What is the quality bar?" with options: ["MVP / early stage", "Production feature", "Flagship / high polish"]
3. "Any specific focus areas?" with options: ["All dimensions", "Typography only", "Layout & spacing only", "Accessibility only", "Responsiveness only", "Copy & UX writing only", "Visual polish only", "Design critique only"]
   (allow_multiple: true)
```

If the user already provided the URL and context in their message, skip redundant questions.

## Phase 1: Visual Capture

Navigate to the page and capture its current state:

1. **Navigate**: open the URL.
2. **Screenshot**: capture the visual state.
3. **Snapshot**: get the aria/accessibility tree.
4. **Source files**: Ask the user which source files to review, or infer from the page structure, and read them.

Store all captured context -- it gets passed to every subagent.

## Phase 2: Parallel Reviews

Launch one read-only subagent per dimension (the `Agent` tool in Claude Code, `Task` in Cursor), all in a
single message so they run in parallel.

For each dimension, the subagent reads its Impeccable reference file, applies the assessment criteria to the captured context, and returns structured findings.

### Subagent Definitions

Each subagent prompt follows this template. Replace `{DIMENSION}`, `{REFERENCE_PATH}`, and `{CRITERIA}` per dimension:

```
You are reviewing a frontend page for {DIMENSION} issues.

First, read the reference file at {REFERENCE_PATH} and the quality floor at
{IMPECCABLE}/reference/craft-floor.md. Use their assessment criteria only. This is a read-only pass that
returns findings, so skip anything they say about running commands, spawning subagents, saving
snapshots, or editing files.

Then analyze the page using this context:
- Design context: {design_context from .impeccable.md or instructions}
- Source files to review: {list of files and their contents}

Additional criteria to focus on:
{CRITERIA}

Scope:
- Report small, targeted fixes only (a CSS value, a token, a string, a missing attribute). Structural
  rewrites, component replacements, and architectural changes are out of scope for this review.
- Return each finding in this structure, so findings from different reviewers can be merged:
  - location: file path and line number, or CSS selector
  - severity: Critical / High / Medium / Low
  - issue: what is wrong (one sentence)
  - recommendation: the exact change to make (e.g. "Change `font-size: 14px` to `font-size: 1rem`")
  - effort: trivial / small

Return findings as a numbered list. If no issues found, say "No issues found."
```

The 7 dimensions:

| # | Dimension | Reference path | Criteria Focus |
|---|-----------|-----------|----------------|
| 1 | **Audit** | `reference/audit.md` | Accessibility (contrast, ARIA, keyboard, semantics), performance (layout thrashing, expensive animations), theming (hard-coded colors, dark mode), responsive (fixed widths, touch targets), anti-patterns (AI slop tells) |
| 2 | **Critique** | `reference/critique.md` | Visual hierarchy, information architecture, emotional resonance, composition & balance, discoverability, typography as communication, color purpose, states & edge cases, microcopy |
| 3 | **Typography** | `reference/typeset.md` | Font choices (generic defaults?), type scale consistency, hierarchy clarity, readability (line length, line height), weight consistency, font loading |
| 4 | **Layout** | `reference/layout.md` | Spacing system consistency, visual rhythm (tight grouping vs generous separation), grid usage, card monotony, hierarchy through space, squint test |
| 5 | **Responsive** | `reference/adapt.md` | Breakpoint coverage, touch targets (44px minimum), content reflow, orientation handling, input method adaptation |
| 6 | **Copy** | `reference/clarify.md` | Error messages, form labels, button/CTA text, empty states, loading states, help text, terminology consistency |
| 7 | **Polish** | `reference/polish.md` | Pixel alignment, interaction states (all 8 states), transitions & easing, icon consistency, focus indicators, reduced motion support |

All reference paths are under `{IMPECCABLE}/`. Pass each subagent the resolved absolute path.

**The Polish subagent also reads [css-polish-details.md](css-polish-details.md)** (in this skill
directory) and applies its checklist. Append this line to the Polish subagent's prompt, after the
Impeccable reference path:

```
Also read the CSS polish checklist at {ui-review skill dir}/css-polish-details.md and report any
missing details: concentric border radius, tabular numbers, text-wrap balance/pretty, font
smoothing, and image outlines.
```

**If the user selected specific focus areas** in Phase 0, only launch those subagents.

## Phase 3: Aggregate and Deduplicate

After all subagents return:

1. **Collect** all findings from every subagent.
2. **Deduplicate**: If multiple subagents flagged the same issue (e.g., "contrast too low" from audit and polish), merge into one finding. Keep the most specific recommendation.
3. **Assign severity**: Use the highest severity any subagent gave. Severity guide:
   - **Critical**: Blocks core functionality or violates WCAG A.
   - **High**: Significant usability/accessibility impact, WCAG AA violation.
   - **Medium**: Quality issues, readability concerns, inconsistencies.
   - **Low**: Minor polish, optimization opportunities.
4. **Categorize**: Assign each finding to one category: `accessibility` / `typography` / `layout` / `responsive` / `copy` / `visual-polish` / `design`.

## Phase 4: Plan Artifact

Generate the final review report following the template in [review-template.md](review-template.md).

Present the full report to the user. Every finding must include the explicit recommendation (the exact change to make).

After presenting, ask the user: "Would you like me to apply any of these recommendations?"

## Anti-Patterns

- Don't suggest vague fixes ("improve the contrast"). Be specific ("Change `color: #999` to `color: var(--text-secondary)` on line 42").
- Don't flag an issue without saying how it affects users.
