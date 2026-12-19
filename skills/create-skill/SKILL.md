---
name: create-skill
description: >-
  Author or audit agent skills: gather requirements, write SKILL.md with
  frontmatter, structure supporting files, and verify quality. Use when
  creating a new skill, reviewing an existing skill, or asking about
  SKILL.md format and best practices.
---

# Create & Audit Skills

Skills are markdown files that teach the agent specialized workflows. This skill covers both **creating** new ones and **auditing** existing ones.

## Before You Begin: Gather Requirements

Before creating a skill, gather:

1. **Purpose and scope**: What task or workflow does this skill handle?
2. **Target location**: Personal (`~/.claude/skills/`, `~/.cursor/skills/`) or project (`.claude/skills/`, `.cursor/skills/`)?
3. **Trigger scenarios**: When should the agent apply this skill?
4. **Key domain knowledge**: What does the agent need that it wouldn't already know?
5. **Output format**: Any required templates, formats, or styles?
6. **Existing patterns**: Conventions or examples to follow?

### Verbatim text from the user

If the user includes exact wording, use it **verbatim** in `SKILL.md`. Do not paraphrase, soften, or expand their copy.

### Inferring from context

If conversation context exists, infer the skill from what was discussed: workflows, patterns, or domain knowledge that emerged.

### Gathering information

Use the agent's question tool (`AskUserQuestion` in Claude Code, `AskQuestion` in Cursor) for structured gathering:

```
- "Where should this skill be stored?" → ["Personal (all my projects)", "Project (shared via the repo)"]
- "Should this skill include executable scripts?" → ["Yes", "No"]
```

---

## Auditing an Existing Skill

When auditing a skill, run the Summary Checklist (bottom of this file) against it and report:

### Report format

| Severity | Meaning |
|----------|---------|
| **Must fix** | Violates core quality rules (broken frontmatter, over line limit, missing WHAT/WHEN) |
| **Should fix** | Hurts discoverability or wastes tokens (vague description, redundant sections) |
| **Nice to have** | Polish (could extract to reference file, terminology tweak) |

For each finding:
1. State the problem in one line
2. Cite the specific lines or section
3. Suggest a concrete fix

End with a summary table of all findings by severity.

---

## Skill File Structure

### Directory layout

```
skill-name/
├── SKILL.md              # Required - main instructions
├── reference.md          # Optional - detailed docs
├── examples.md           # Optional - usage examples
└── scripts/              # Optional - utility scripts
```

### Storage locations

| Type | Claude Code | Cursor | Scope |
|------|-------------|--------|-------|
| Personal | `~/.claude/skills/skill-name/` | `~/.cursor/skills/skill-name/` | All your projects |
| Project | `.claude/skills/skill-name/` | `.cursor/skills/skill-name/` | Shared via repository |

### SKILL.md structure

```markdown
---
name: your-skill-name
description: Brief description of what this skill does and when to use it
---

# Your Skill Name

## Instructions
Clear, step-by-step guidance for the agent.

## Examples
Concrete examples of using this skill.
```

### Required metadata

| Field | Requirements | Purpose |
|-------|--------------|---------|
| `name` | Max 64 chars, lowercase letters/numbers/hyphens | Unique identifier |
| `description` | Max 1024 chars, non-empty | Discovery and auto-invocation |

---

## Writing Effective Descriptions

The description drives skill discovery. Include both **WHAT** (capabilities) and **WHEN** (trigger scenarios).

### Format

- Max 1024 chars, third person
- First sentence: what the skill does
- Second sentence: `Use when [specific triggers]`
- Trigger signals can include keywords, contexts, **and file types** (e.g. PDFs, .csv, Dockerfiles)

### Best practices

1. **Third person** (the description is injected into the system prompt):
   - Good: "Processes Excel files and generates reports"
   - Bad: "I can help you process Excel files"

2. **Specific trigger terms**:
   - Good: "Extract text from PDF files, fill forms, merge documents. Use when working with PDFs or document extraction."
   - Bad: "Helps with documents"

### Examples

```yaml
description: Generate commit messages by analyzing git diffs. Use when writing commit messages or reviewing staged changes.

description: Review code for quality, security, and best practices. Use when reviewing pull requests or code changes.
```

---

## Core Authoring Principles

### 1. Concise is key

The context window is shared. Every token competes for space.

The agent is already smart. Only add context it doesn't have. Challenge each paragraph: "Does this justify its token cost?"

```markdown
# Good
Use pdfplumber for text extraction:
\`\`\`python
with pdfplumber.open("file.pdf") as pdf:
    text = pdf.pages[0].extract_text()
\`\`\`

# Bad
PDF (Portable Document Format) files are a common file format...
there are many libraries available... we recommend pdfplumber
because it's easy to use...
```

### 2. Keep SKILL.md under 500 lines

Extract detailed reference material into separate files.

### 3. Progressive disclosure

Essential info in SKILL.md. Detailed reference in linked files the agent reads only when needed.

```markdown
## Additional resources
- For pattern examples, see [patterns.md](patterns.md)
```

Keep references one level deep. Deeply nested references get partially read.

### 4. Degrees of freedom

| Freedom | When | Example |
|---------|------|---------|
| **High** (text) | Multiple valid approaches | Code review guidelines |
| **Medium** (pseudocode) | Preferred pattern with wiggle room | Report generation |
| **Low** (scripts) | Fragile ops, consistency critical | Database migrations |

### 5. Plain sentences, each with its reason

Write a rule the way you would say it to a colleague, with the reason in the same sentence: "Show the draft before
running `gh issue create`, because an issue is public the moment it exists." Current models over-apply capitalized
rules ("NEVER", "MUST", "IMPORTANT"), including in places the rule was never meant for. The reason is what tells the
agent where the rule stops.

State each rule once. A "Critical Rules" section followed by an "Anti-Patterns" section that repeats it in the
negative doubles the tokens and adds nothing.

### 6. Goal first, steps where order matters

Say what the skill is for and what a good result looks like. Number the steps only for a real procedure (a release,
a migration, a fixed report format). For work that takes judgment, the agent picks better steps than a script written
in advance.

### 7. A skill is a prompt, so enforce what must hold with code

An agent can skip an instruction. When something has to happen every time (validate the output, never write outside
a folder), put it in a script the skill runs, or point the user to a hook or CI check, and keep one sentence in the
skill saying why.

### 8. Name capabilities, not one agent's tools

"Ask with the agent's question tool" and "drive a real browser" work in every agent. A hardcoded tool name
(`AskQuestion`, one MCP server's `navigate`) works in one. Where the exact name helps, give it per agent in
parentheses.

---

## Anti-Patterns

### 1. Too many options
```markdown
# Bad
"You can use pypdf, or pdfplumber, or PyMuPDF..."

# Good
"Use pdfplumber. For scanned PDFs needing OCR, use pdf2image + pytesseract."
```

### 2. Time-sensitive information
Don't tie instructions to dates. Use a "deprecated" section if needed.

### 3. Inconsistent terminology
Pick one term and stick with it: always "endpoint" (not mixing "URL", "route", "path").

### 4. Vague skill names
- Good: `processing-pdfs`, `analyzing-spreadsheets`
- Bad: `helper`, `utils`, `tools`

### 5. Windows-style paths
Use forward slashes: `scripts/helper.py`

### 6. Absolute paths to one machine
`/Users/name/...` works for one person. Use paths relative to the skill folder.

### 7. Describing what the agent can read
A tour of the repo's folders or stack goes stale and tells the agent nothing it would not find. Write what the code
does not show.

### 8. Patches for an old model's mistake
A rule added because a model got something wrong months ago may now cause a different mistake. Re-test before keeping it.

---

## When to Add Scripts

Add utility scripts when:
- The operation is deterministic (validation, formatting, parsing)
- The same code would be regenerated every run
- Errors need explicit, consistent handling

Scripts save tokens (no code in context) and improve reliability vs. generated code. For pattern examples, see [patterns.md](patterns.md).

---

## Skill Creation Workflow

### Phase 1: Discovery

Gather:
1. Purpose and primary use case
2. Storage location (personal vs project)
3. Trigger scenarios
4. Requirements or constraints
5. Existing examples or patterns

### Phase 2: Design

1. Draft the skill name (lowercase, hyphens, max 64 chars)
2. Write a specific, third-person description
3. Outline main sections
4. Identify if supporting files or scripts are needed

### Phase 3: Implementation

1. Create the directory structure
2. Write SKILL.md with frontmatter
3. Create supporting reference files if needed
4. Create utility scripts if needed

### Phase 4: Review with the user

Present the draft and ask:
- Does this cover your use cases?
- Anything missing or unclear?
- Should any section be more or less detailed?

Apply feedback before running the verification checklist.

### Phase 5: Verification

Run the Summary Checklist below. Fix anything that fails before delivering.

---

## Common Patterns

For pattern examples and a complete skill template, see [patterns.md](patterns.md).

---

## Summary Checklist

Before finalizing any skill (creation or audit), verify:

### Core quality
- [ ] Description is specific and includes trigger terms
- [ ] Description includes both WHAT and WHEN
- [ ] Description follows two-sentence format (what / "Use when...")
- [ ] Written in third person
- [ ] SKILL.md body is under 500 lines
- [ ] Consistent terminology throughout
- [ ] Examples are concrete, not abstract
- [ ] Rules are plain sentences with reasons: no capitalized emphasis, each stated once
- [ ] Anything that must hold every time is a script or check, not only a sentence
- [ ] No tool names or paths that work in only one agent or on one machine

### Structure
- [ ] File references are one level deep
- [ ] Progressive disclosure used appropriately
- [ ] Workflows have clear steps
- [ ] No time-sensitive information

### If including scripts
- [ ] Scripts solve problems rather than punt
- [ ] Required packages are documented
- [ ] Error handling is explicit and helpful
- [ ] No Windows-style paths
