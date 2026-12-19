#!/usr/bin/env bash
# Every check this repo has, in one place. CI and the Stop hook
# (.claude/hooks/on-stop.sh) both run this file, so what passes here passes
# there. It runs every check and lists the failures at the end, instead of
# stopping at the first one.
#
# Bash 3.2 compatible, like install.sh: it also runs on macOS.
set -u
cd "$(dirname "$0")/.." || exit 1

failed=""
run() {
  local name="$1"; shift
  echo "== $name"
  if "$@"; then
    echo "ok: $name"
  else
    failed="$failed"$'\n'"  - $name"
  fi
  echo
}

lint_shell() {
  # A fresh CI or cloud machine may not have shellcheck yet. On a laptop,
  # installing it is the owner's call, so there this only says how.
  if ! command -v shellcheck >/dev/null 2>&1; then
    if [ "${CI:-}" = "true" ] || [ "${CLAUDE_CODE_REMOTE:-}" = "true" ]; then
      echo "shellcheck missing, installing it with apt-get"
      (apt-get update -qq && apt-get install -y -qq shellcheck) >/dev/null 2>&1 \
        || (sudo apt-get update -qq && sudo apt-get install -y -qq shellcheck) >/dev/null 2>&1
    fi
  fi
  if ! command -v shellcheck >/dev/null 2>&1; then
    echo "shellcheck is not installed: brew install shellcheck, or apt-get install shellcheck"
    return 1
  fi
  local f
  for f in install.sh scripts/check.sh .claude/hooks/on-stop.sh; do
    if [ -f "$f" ]; then shellcheck "$f" || return 1; fi
  done
}

# Install every skill into a throwaway folder, the way a user's machine is
# wired, and confirm each one resolves to a real SKILL.md. This is what catches
# a dangling vendor symlink or an install path that broke. It never touches
# ~/.claude or ~/.cursor.
smoke_install() {
  local target log expected=0 linked=0 item status=0
  target="$(mktemp -d)" || return 1
  log="$target.log"
  if ! bash install.sh --symlink --all --force --target "$target" >"$log" 2>&1; then
    echo "install.sh --symlink --all failed:"
    tail -n 20 "$log"
    status=1
  fi
  for item in skills/*; do
    if [ -d "$item" ] || [ -L "$item" ]; then expected=$((expected + 1)); fi
  done
  for item in "$target"/*; do
    if [ -f "$item/SKILL.md" ]; then
      linked=$((linked + 1))
    else
      echo "does not resolve to a SKILL.md: $(basename "$item")"
      status=1
    fi
  done
  if [ "$linked" -ne "$expected" ]; then
    echo "installed $linked of $expected skills"
    status=1
  else
    echo "$linked of $expected skills installed and resolving"
  fi
  rm -rf "$target" "$log"
  return "$status"
}

help_runs() { bash install.sh --help >/dev/null; }

run "shellcheck" lint_shell
run "install.sh --help" help_runs
run "install.sh --check (frontmatter, catalogs, em dashes)" bash install.sh --check
run "install smoke test" smoke_install

if [ -n "$failed" ]; then
  echo "FAILED:$failed"
  exit 1
fi
echo "All checks passed."
