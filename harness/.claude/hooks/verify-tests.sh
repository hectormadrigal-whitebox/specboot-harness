#!/usr/bin/env bash
# Stop — the turn does not close with the test suite red.
# Runs $SPECBOOT_TEST_CMD (set it in .claude/settings.json "env", e.g. "uv run --project backend pytest backend")
# only when files outside docs/specs changed. Empty SPECBOOT_TEST_CMD = hook disabled.
# Escape for local spikes: SPECBOOT_ALLOW_WIP=1. Exit 2 = keep the turn open and show stderr.
set -uo pipefail

INPUT=$(cat)
printf '%s' "$INPUT" | grep -qE '"stop_hook_active"[[:space:]]*:[[:space:]]*true' && exit 0
[[ -n "${SPECBOOT_TEST_CMD:-}" ]] || exit 0
[[ "${SPECBOOT_ALLOW_WIP:-0}" == "1" ]] && exit 0

ROOT="${CLAUDE_PROJECT_DIR:-$(git rev-parse --show-toplevel 2>/dev/null || pwd)}"
cd "$ROOT" || exit 0

CHANGED=$( { git diff --name-only HEAD 2>/dev/null; git ls-files --others --exclude-standard 2>/dev/null; } \
  | grep -vE '^(openspec/|docs/|ai-specs/|\.claude/|\.git/)|\.md$|^\.gitignore$|^\.mcp\.json$' || true)
[[ -n "$CHANGED" ]] || exit 0

if OUT=$(timeout 600 bash -c "$SPECBOOT_TEST_CMD" 2>&1); then
  exit 0
fi
{
  echo "The test suite fails, so the turn cannot close yet. Output of \`$SPECBOOT_TEST_CMD\`:"
  printf '%s\n' "$OUT" | tail -30
  echo "Fix the code (or the test, if the spec says so) and re-run. For a local spike set SPECBOOT_ALLOW_WIP=1 (remove it before the PR)."
} >&2
exit 2
