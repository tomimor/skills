---
name: improve-prompt
description: >-
  Critique and rewrite a prompt using current prompt engineering practice:
  a clear goal with the reason behind each rule, plain sentences over
  emphasis, positive instructions, examples and structure where they help,
  and an explicit output format. Asks 1-3 targeted questions to fill missing
  context, then returns a short critique plus a drop-in rewritten prompt. Use
  when the user wants to improve, refine, audit, fix, or rewrite a prompt,
  system prompt, CLAUDE.md, AGENTS.md, or skill.
---

# Improve Prompt

Take a prompt and make it better. Critique it against a short list of prompting principles, then produce a drop-in rewritten version. Ask the user only for context the prompt itself does not already provide.

Current models follow instructions closely and infer intent well. Most old prompts fail today by saying too much, too loudly, so expect the rewrite to be shorter than the original more often than longer.

## Core Principles

The audit lens. Every finding in the critique maps back to one of these.

1. **Clear and direct.** A new employee with no context could follow the prompt. If they'd be confused, the model will be too. Be specific about the desired output and constraints.
2. **Say why.** Give the reason behind a rule: "use the auth helper in API routes, because it refreshes expired tokens." With the reason, the model applies the rule where it was meant. Without it, the rule gets applied everywhere or nowhere.
3. **Goal over steps.** State the goal and what "done" looks like, and let the model choose the steps. Keep numbered steps for a real procedure where order matters (a release, a migration, a fixed report).
4. **Plain over emphatic.** Write rules as normal sentences. Capitals ("IMPORTANT", "NEVER", "MUST") were needed by older models. Current ones over-apply a shouted rule, including where it was never wanted.
5. **Positive instructions over negatives.** Tell the model what to do, not what to avoid. Replace "do not use markdown" with "respond in plain prose paragraphs."
6. **Examples where description fails.** When the format or the judgment call is hard to put in words, include 3-5 varied examples in `<example>` tags. Models copy examples closely, so uniform examples produce uniform output. Skip examples for simple instructions.
7. **Structure when content is mixed.** When a prompt mixes instructions, context, examples, and variable inputs, wrap each type in its own tag (`<instructions>`, `<context>`, `<input>`) so the model can't confuse them. A short prompt with one kind of content needs none.
8. **A role only when it changes behavior.** One sentence that sets domain, audience, or tone helps ("You are reviewing this as a security engineer"). "You are a helpful assistant" adds nothing.
9. **Match prompt style to desired output.** Want plain text? Strip markdown from the prompt. Want JSON? Show the schema. The output mirrors the prompt's form.
10. **Action vs suggestion explicitness.** "Suggest improvements" gets suggestions. "Make these edits" gets edits. Pick one on purpose.
11. **Long context: data on top, query at the bottom, ground in quotes.** For 20k+ token inputs, place documents first, then instructions. Ask the model to quote relevant passages before answering.
12. **A prompt is a request, not a lock.** If a rule has to hold every time (never touch production, always run the tests), the prompt cannot guarantee it. Flag it in the critique: it belongs in a permission rule, a hook, a validator, or a CI check, with one plain sentence left in the prompt.
13. **Cut what the model no longer needs.** Descriptions of things it can read for itself (folder layouts, the tech stack), "think hard" and "be thorough" (set the effort level instead), and patches for a mistake an older model made months ago.

## Workflow

### Step 1: Read the input prompt verbatim

Treat the prompt as source code. Do not paraphrase. If the user has not pasted the prompt yet, ask them to paste it before doing anything else.

### Step 2: Gap analysis (silent)

Run the prompt through the principles. Note which are missing, weak, or contradictory. Look specifically for:

- Vague verbs ("help with", "deal with", "handle")
- Rules with no reason attached
- Capitalized emphasis, or the same rule stated two or three times
- Negative-only instructions ("don't", "never", "avoid") with no positive alternative
- Step lists where a stated goal would do
- Missing output format spec
- Long mixed context with no structure
- Examples that are too uniform (the model will overfit to the pattern)
- Action verbs that don't match the user's actual intent
- Rules that must never be broken, living only in the prompt

The **Anti-Patterns** section below lists concrete surface forms of these categories.

### Step 3: Ask 1-3 questions

Use the agent's question tool (`AskUserQuestion` in Claude Code, `AskQuestion` in Cursor). Only ask about context that is not already in the prompt. Typical questions, in priority order:

1. **Use case / target system.** "Where will this prompt run? Standalone chat, API pipeline, agent loop, eval harness, an always-loaded file like CLAUDE.md?"
2. **Desired output format.** "What should the output look like? Plain prose, JSON, structured report, code-only?"
3. **Success criteria.** "What does a good response look like? What failure mode are you trying to fix?"

One question at a time, each with an "Other / explain" option. Stop asking as soon as you have enough to rewrite.

### Step 4: Produce the critique

Short, scannable, capped at ~7 findings. Format:

```
## Critique

| Severity     | Finding                                | Principle              |
|--------------|----------------------------------------|------------------------|
| Must fix     | No output format specified             | Clear and direct       |
| Should fix   | "NEVER touch the config" has no reason | Say why                |
| Should fix   | "Don't be verbose" with no positive    | Positive over negative |
| Nice to have | Examples all use the same edge case    | Examples               |
```

Severities:

- **Must fix**: the prompt will likely produce wrong or unusable output as-is.
- **Should fix**: the prompt works but leaks tokens, drifts in style, over-applies a rule, or under-specifies.
- **Nice to have**: polish, naming, ordering.

If more than 7 findings, group them ("Multiple negative-only instructions throughout, see rewrite") rather than enumerating each.

List any rule that belongs outside the prompt (principle 12) under its own line, **Enforce elsewhere**, with where it should go.

### Step 5: Produce the rewrite

A single fenced code block, drop-in ready. No prose between the critique and the rewrite other than a one-line header. The user should be able to copy-paste the block straight into their system prompt.

After the block, add a 2-4 line **What changed** note summarizing the biggest moves (reasons added, emphasis removed, steps collapsed into a goal, format spec made explicit, examples added).

## Rewrite Rules

The rewrite:

- **Preserves the user's intent verbatim** where they stated it. If they wrote "must be under 200 tokens," keep that exact constraint.
- **Opens with the goal.** A role sentence comes first only when it changes behavior (principle 8).
- **Gives each rule its reason**, in the same sentence. If the reason is unknown, ask rather than invent one.
- **Writes rules as plain sentences**, once each.
- **Uses XML tags** when the prompt mixes instructions, context, examples, or variable inputs, with consistent, descriptive tag names.
- **States output format explicitly.** Even if it's "plain prose with no markdown," say it.
- **Replaces negative-only instructions** with positive ones. Keep the negative only when the positive alternative is unclear.
- **Puts long reference material at the top, the query at the bottom.** Wrap documents in `<document>` tags with `<source>` metadata when there are multiple.
- **Matches the style of the desired output.** If the output should be plain text, write the prompt in plain text. If JSON, include a schema.
- **Includes 3-5 diverse examples** for non-trivial extraction, classification, or formatting tasks, and none for simple instructions.

The rewrite does not:

- Add features or constraints the user did not request.
- Pad the prompt with hedging language ("please try to", "if possible").
- Introduce Claude-, GPT-, or model-specific knobs the user did not ask for.

## Anti-Patterns to Fix on Sight

- **"Be helpful / be concise / be professional"**: vague. Replace with concrete behavior or examples.
- **"IMPORTANT: always use X"**: lowercase it and add the reason and the scope ("use X in API routes, because...").
- **"Think step by step / think hard / be thorough"**: remove. That is an effort setting, not a prompt line.
- **"Don't hallucinate"**: tell the model what to do instead, for example "Only state claims supported by the provided documents. If unsure, say 'not in the documents.'"
- **"You are an AI assistant"**: generic role, no signal. Give a role tied to the task, or none.
- **Stacked negatives** ("don't do X, don't do Y, never do Z"): convert to a positive spec or a single `<constraints>` block.
- **A rules section and an anti-patterns section saying the same things**: keep one.
- **Examples wrapped in prose**: pull them into `<example>` tags so the model can find the boundary.
- **Output format described in adjectives** ("a clean, well-formatted response"): show a literal template instead.

## Rewrite Self-Check

Before delivering the rewrite, confirm:

- [ ] Goal is stated before any constraints
- [ ] Every rule carries its reason, in a plain sentence, stated once
- [ ] Output format is explicit (schema, template, or concrete description)
- [ ] XML tags used wherever instructions / context / examples / input are mixed
- [ ] No instruction is negative-only when a positive alternative exists
- [ ] Examples (if used) are 3-5, diverse, and wrapped in `<example>` tags
- [ ] Long reference material is at the top; the actual query is at the bottom
- [ ] Prompt style matches the desired output style
- [ ] User's verbatim constraints are preserved
- [ ] Rules that must hold every time are flagged for enforcement outside the prompt
- [ ] Critique cites the specific principle each finding violates
