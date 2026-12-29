#!/bin/sh
# reset-project.sh — Resets the project scaffold to a clean state.
#
# What this script clears:
#   - logs/agent-activity.md  (truncated, not deleted)
#
# Requirements are GitHub issues (see skills/write-requirements/SKILL.md):
# there are no requirement files to reset. Closing/reopening epics and
# features is done on GitHub (issue state), not by this script — this script
# only lists open requirement issues for reference.
#
# What this script NEVER touches:
#   - agents/        (reusable scaffold — never modified by reset)
#   - kb/templates/  (boilerplate templates)
#   - scripts/       (this script itself)
#
# Usage: sh scripts/reset-project.sh
#        Run from the repository root.

set -euo pipefail

# ── Resolve workspace root ────────────────────────────────────────────────────
# The script is at scripts/reset-project.sh, so root is one level up.
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

LOG_FILE="$ROOT/logs/agent-activity.md"

# ── Collect what will be cleared ─────────────────────────────────────────────
# Requirement issues (open epics) — listed for reference, not modified.
OPEN_ISSUES="$(gh issue list --label epic --state open --json number,title \
  --jq '.[] | "#\(.number) \(.title)"' 2>/dev/null || true)"
ISSUE_COUNT=0
for i in $OPEN_ISSUES; do ISSUE_COUNT=$(( ISSUE_COUNT + 1 )); done

# ── Print summary and ask for confirmation ────────────────────────────────────
echo ""
echo "  PROJECT RESET"
echo "  ─────────────────────────────────────────────────────"
echo "  This will permanently clear:"
echo ""
echo "    Activity log: $LOG_FILE (content cleared, file kept)"
echo ""
echo "  Requirements are GitHub issues — NOT touched by this script."
echo "  Open epic issues (close them on GitHub if desired):"
if [ "$ISSUE_COUNT" -eq 0 ]; then
  echo "      (none found / gh unavailable)"
else
  for i in $OPEN_ISSUES; do printf "      %s\n" "$i"; done
fi
echo ""
echo "  The following are NOT touched:"
echo "    agents/  |  kb/templates/  |  scripts/  |  GitHub issues"
echo "  ─────────────────────────────────────────────────────"
echo ""

# Read confirmation from the terminal even when stdin is piped
printf "  Proceed? (y/N): "
read -r CONFIRM </dev/tty

if [ "$CONFIRM" != "y" ] && [ "$CONFIRM" != "Y" ]; then
  echo "  Aborted — nothing was changed."
  exit 0
fi

echo ""

# ── Truncate the activity log ─────────────────────────────────────────────────
if [ -f "$LOG_FILE" ]; then
  # Overwrite with an empty header so the file remains valid markdown
  printf '# Agent Activity Log\n\n| Date | Agent | Action | Files Affected |\n|---|---|---|---|\n' > "$LOG_FILE"
  echo "  Activity log cleared: $LOG_FILE"
else
  echo "  Activity log not found (skipped): $LOG_FILE"
fi

echo ""
echo "  Reset complete."
