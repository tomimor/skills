---
name: investigate
description:
  Systematic root-cause debugging: no fix until the cause is confirmed. Walks an investigation through five phases --
  collect, pattern-match, hypothesize, fix, verify. Use when the user says debug this, fix this bug, why is this
  broken, root cause, or investigate.
---

# Investigate

_Adapted from [garrytan/gstack](https://github.com/garrytan/gstack)'s `/investigate` skill. Restructured for this repo's
conventions and decoupled from gstack-specific telemetry. Original credit to Garry Tan and contributors._

Debug a bug methodically. Find the root cause **before** writing a fix.

## Root cause first

**No fix without a confirmed root cause.** Until you can explain in one sentence why the bug happens, keep
investigating instead of writing the fix. A patch on a symptom leaves the bug in place and removes the evidence that
would have found it. Logs, failing tests, and other instrumentation are part of investigating, so add those freely.

## Rules

1. **One hypothesis at a time.** State it, then prove or disprove it before moving on. Two at once and you can't tell
   which one the evidence speaks to.
2. **Three failed hypotheses mean your picture of the bug is wrong.** Go back to Phase 1 and widen what you collect
   instead of guessing a fourth time. If a second round also fails, report what was tried and what is left (status
   `ESCALATE`) rather than shipping a guess.
3. **Minimal fix.** The diff that touches the root cause and nothing else. Drive-by cleanups go in a separate task,
   so the fix stays reviewable and revertable.
4. **Add a regression test.** A bug without a test that would catch it again is a bug waiting to come back.
5. **Reproduce first.** If you can't reproduce, say so. A fix for a failure you never saw can't be shown to work.

## Workflow

### Phase 1: Collect

Before forming any hypothesis, gather:

- **Symptoms.** What does the user observe? Error message verbatim, stack trace, expected vs actual.
- **Recent changes.** `git log --since="7 days ago" --oneline -- <suspect-area>` and `git blame` on the failing line.
- **Reproduction.** Steps to trigger the bug locally. If intermittent, note frequency and conditions.
- **Surrounding code.** Read the failing function and its callers. Do not skim.

Output of this phase: one or two written sentences describing what is happening and where.

### Phase 2: Pattern-match

Before designing a custom theory, check known bug shapes:

- Race condition / TOCTOU
- Nil / undefined propagation (a `None` snuck past a check)
- Cache staleness or stale closure
- Off-by-one / boundary
- Wrong assumption about ordering, async, or retry
- Type coercion (string vs number, timezone)
- Permission / auth at a layer above the failing code

If the symptom matches a known pattern, your first hypothesis is that pattern. If nothing matches, search the codebase
for the error string and read prior fixes in `git log --all --grep=<error-keyword>`.

### Phase 3: Hypothesize and test

For each hypothesis, in order:

1. **State it in one sentence.** "The bug happens because X."
2. **Predict an observation that would confirm it.** "If true, then logging Y at line Z will show ..."
3. **Test the prediction.** Run the code, add a log, write a failing test, inspect state.
4. **Score it.** Confirmed / refuted / inconclusive. Inconclusive counts as a failure for the 3-strike rule.

If confirmed, advance to Phase 4. If refuted, discard and try the next hypothesis. After three failures, apply rule 2.

### Phase 4: Fix

Once the root cause is confirmed:

- Write the **smallest** diff that addresses the root cause.
- Add a regression test that fails before the fix and passes after.
- Run the full test suite for the affected area, not just the new test.
- A fix that touches **more than 5 files** usually means the cause sits one level up, or the change is really a
  refactor. Check which before continuing, and call out the blast radius in the report.

### Phase 5: Verify and report

- Reproduce the original symptom on the patched code. Confirm it is gone.
- Run lint, typecheck, and tests one more time.
- Output a structured report:

```
### Root cause
One sentence.

### Evidence
What confirmed the hypothesis.

### Fix
File(s) touched and what changed.

### Regression test
Path and what it asserts.

### Concerns / open questions
Anything you couldn't verify (e.g. only reproduces in prod, depends on staging data).
```

## Status

End every investigation with one of:

- **DONE** -- root cause confirmed, fix applied, tests pass, original symptom is gone.
- **DONE_WITH_CONCERNS** -- fix applied but something can't be verified locally (intermittent, staging-only, external
  dependency). State exactly what to verify in prod.
- **ESCALATE** -- two rounds of hypotheses failed, or the issue spans architecture you shouldn't unilaterally change.
  Hand back to the user with what was tried and what's left.

## Anti-Patterns

- Don't add try/catch to make the error disappear. That hides the symptom and keeps the cause.
