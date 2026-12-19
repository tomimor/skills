#!/bin/bash
# Stop hook. In a cloud session, Claude may not finish while scripts/check.sh
# fails: the failure output is handed back and it keeps working.
#
# Exit codes Claude Code acts on: 0 lets Claude stop, 2 sends stderr back to
# Claude, anything else is reported to the user as a broken hook.

# Cloud sessions only. Hooks run outside the sandbox, and on a laptop a check
# after every turn is the owner's call, not the repo's.
[ "${CLAUDE_CODE_REMOTE:-}" = "true" ] || exit 0

cd "${CLAUDE_PROJECT_DIR:-}" || exit 2

log="${TMPDIR:-/tmp}/skills-check.log"
tries="${TMPDIR:-/tmp}/skills-check.tries"

if bash scripts/check.sh >"$log" 2>&1 </dev/null; then
  rm -f "$tries"
  exit 0
fi

# Still failing after three tries: let Claude stop, so a check that cannot
# pass does not hang the session. The work is then unverified, which is why CI
# runs the same script on the pull request.
echo try >>"$tries"
if [ "$(wc -l <"$tries")" -gt 3 ]; then
  rm -f "$tries"
  echo '{"systemMessage": "scripts/check.sh is still failing after three tries. Treat this work as unverified."}'
  exit 0
fi

{
  echo "scripts/check.sh failed:"
  tail -n 80 "$log" | tail -c 8000
  echo "If a check is wrong or you can't reach something, don't work around it. Say what's blocking you."
} >&2
# Keep this line: with empty stdout, a failure can read as a missing script.
echo "Checks failed"
exit 2
