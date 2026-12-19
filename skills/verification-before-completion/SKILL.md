---
name: verification-before-completion
description: >-
  Runs a fresh proof command and reads its output before any "done" / "fixed"
  / "works" / "passing" / "ready to commit" / "ready to merge" claim. Use when
  about to assert that a change succeeded, before committing, before opening a
  PR, or before marking a task as finished.
---

# Verification Before Completion

Don't claim "done" without fresh, executed proof. Adapted from
[obra/superpowers](https://github.com/obra/superpowers).

## What counts as evidence

A command run against the current state of the code, its output read, and the
output supporting the claim.

These are not evidence, because none of them observes the code as it is now:
confidence, a green run from before the last edit, a subagent's report of
success, a diff that looks right, a passing linter (the rule didn't trigger),
or a passing type check (the types align).

## The gate

1. **Pick the proof command.** If the repo has one check entry point (for
   example `scripts/check.sh`, or a check command named in `AGENTS.md` or
   `CLAUDE.md`), that is the proof for "ready to commit". For a narrower claim,
   run the narrower command: the one test file, the build, the type check. For
   behavior in a web app, run the app and exercise the path (the `qa-manual`
   skill).
2. **Run it now**, in the current tree.
3. **Read the whole output**, including warnings and partial failures.
4. **For a bug fix, show the failure is gone.** Run a case that failed before
   the fix, not only cases that always passed.
5. **State the conclusion with the evidence.**

## Output format

- The command that was run.
- The relevant output (quoted, or a path to the log when it is long).
- An explicit `Verified:` or `Not verified:` statement.

> **Verified.**
>
> Ran: `pnpm test src/auth/oauth.test.ts`
>
> Output: `Tests: 12 passed, 12 total`. The case
> `redirects on missing state param` (the original bug) now passes.

When the gate fails, say so the same way:

> **Not verified.**
>
> Ran: `pnpm test src/auth/oauth.test.ts`
>
> Output: 1 failing, `redirects on missing state param`: expected 302, got
> 500. Need to handle the null branch in `callback.ts:42` before claiming done.

## This skill is a prompt, not a lock

An instruction can be skipped. Where a claim has to hold every time, put the
proof command somewhere that runs without being asked: a Stop hook that reruns
the repo's checks, and CI on every pull request. This skill then covers what
those can't judge, which is whether the command that ran proves the claim
being made.

## Pair with

- `qa-manual`: behavior verification of web features.
- `verify-pr`: heavier verification scoped to a whole PR.
- `miguel-review`: reviews the diff for shape; this skill verifies behavior.
