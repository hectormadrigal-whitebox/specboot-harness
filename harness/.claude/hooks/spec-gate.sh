#!/usr/bin/env bash
# PreToolUse (Edit|Write|MultiEdit|NotebookEdit) — SPEC GATE.
# No code and no test is written unless an OpenSpec change is active, its artifacts exist
# (proposal, specs, tasks) and the spec-auditor subagent approved them.
#
# Evidence of approval: the newest (highest version-sorted name, so reports are numbered <YYYY-MM-DD>-<n>-spec-audit.md) openspec/changes/<change>/reports/*spec-audit*.md must start
# (within its first 5 lines) with the line `Verdict: APPROVED`.
#
# Always free to edit: openspec/, docs/, ai-specs/, .claude/, markdown files and dotfiles,
# so the proposal, the audit report and its fixes can always be written.
# Escape hatch (the author's call, by hand): SPECBOOT_SPEC_GATE=0
# Exit 2 = block the tool call and show stderr to the model.
set -uo pipefail

[[ "${SPECBOOT_SPEC_GATE:-1}" == "0" ]] && exit 0

INPUT=$(cat)
FILE=$(printf '%s' "$INPUT" | sed -n 's/.*"\(file_path\|notebook_path\)"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\2/p' | head -n1)
[[ -n "$FILE" ]] || exit 0
FILE="${FILE//\\//}"

# Project root = git toplevel of the file being edited (works inside git worktrees too).
dir="$(dirname "$FILE")"
while [[ ! -d "$dir" && "$dir" != "/" && "$dir" != "." ]]; do dir="$(dirname "$dir")"; done
ROOT="$(git -C "$dir" rev-parse --show-toplevel 2>/dev/null || true)"
[[ -n "$ROOT" ]] || ROOT="${CLAUDE_PROJECT_DIR:-$PWD}"
ROOT="${ROOT//\\//}"
REL="${FILE#"$ROOT"/}"

case "$REL" in
  *..*) echo "Spec gate: path with '..' rejected: $REL" >&2; exit 2 ;;
  openspec/*|docs/*|ai-specs/*|.claude/*|.git/*|*.md|.gitignore|.mcp.json) exit 0 ;;
esac

CHANGES="$ROOT/openspec/changes"
ACTIVE=()
for d in "$CHANGES"/*/; do
  [[ -d "$d" ]] || continue
  n="$(basename "$d")"
  [[ "$n" == "archive" ]] && continue
  ACTIVE+=("$n")
done

if [[ ${#ACTIVE[@]} -eq 0 ]]; then
  cat >&2 <<MSG
Spec gate: there is no active OpenSpec change, so no code or test may be written yet.
Run /enrich-us and /opsx:propose first, then have the spec-auditor subagent approve the change.
Blocked edit: $REL
MSG
  exit 2
fi

# Which change is this work for? The branch name ends with it (feature/RB-12-add-export → add-export),
# the longest match wins; with a single active change, that one.
BRANCH="$(git -C "$ROOT" branch --show-current 2>/dev/null || true)"
CHANGE=""
for n in "${ACTIVE[@]}"; do
  case "$BRANCH" in
    "$n"|*/"$n"|*-"$n") [[ ${#n} -gt ${#CHANGE} ]] && CHANGE="$n" ;;
  esac
done
[[ -z "$CHANGE" && ${#ACTIVE[@]} -eq 1 ]] && CHANGE="${ACTIVE[0]}"

REASON=""
check_change() {
  local c="$1" base="$CHANGES/$1" latest
  REASON=""
  if [[ ! -f "$base/proposal.md" || ! -f "$base/tasks.md" ]] || [[ -z "$(find "$base/specs" -name spec.md 2>/dev/null | head -n1)" ]]; then
    REASON="the change '$c' is incomplete: it needs proposal.md, specs/**/spec.md and tasks.md. Finish /opsx:propose."
    return 1
  fi
  latest="$(ls "$base"/reports/*spec-audit*.md 2>/dev/null | sort -V | tail -n1)"
  if [[ -z "$latest" ]]; then
    REASON="the change '$c' has no spec audit report. Run the spec-auditor subagent and save its report as openspec/changes/$c/reports/<YYYY-MM-DD>-<n>-spec-audit.md."
    return 1
  fi
  if ! head -n 5 "$latest" | grep -qE '^Verdict:[[:space:]]*APPROVED'; then
    REASON="the latest spec audit of '$c' ($(basename "$latest")) is not APPROVED. Apply its corrections to the artifacts and run the spec-auditor again."
    return 1
  fi
  return 0
}

if [[ -n "$CHANGE" ]]; then
  check_change "$CHANGE" && exit 0
else
  # Several active changes and none matches the branch: pass if at least one is approved.
  for n in "${ACTIVE[@]}"; do check_change "$n" && exit 0; done
  REASON="several changes are active (${ACTIVE[*]}) and none is approved. Name the branch feature/<ticket>-<change>."
fi

cat >&2 <<MSG
Spec gate: no code or test is written until the spec is approved — $REASON
Blocked edit: $REL
(Turning the gate off, SPECBOOT_SPEC_GATE=0, is the author's decision, made by hand.)
MSG
exit 2
