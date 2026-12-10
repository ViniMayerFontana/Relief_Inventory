#!/bin/sh
# reset-project.sh — Resets the project scaffold to a clean state.
#
# What this script clears:
#   - logs/agent-activity.md  (truncated, not deleted)
#   - requirements/features/  (all .md files removed)
#   - requirements/epics/     (all .md files removed)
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

FEATURES_DIR="$ROOT/requirements/features"
EPICS_DIR="$ROOT/requirements/epics"
LOG_FILE="$ROOT/logs/agent-activity.md"

# ── Collect what will be deleted ─────────────────────────────────────────────
FEATURE_FILES="$(find "$FEATURES_DIR" -maxdepth 1 -name '*.md' 2>/dev/null || true)"
EPIC_FILES="$(find "$EPICS_DIR"    -maxdepth 1 -name '*.md' 2>/dev/null || true)"

FEATURE_COUNT=0
EPIC_COUNT=0

# Count files (avoid wc -l issues with empty output)
for f in $FEATURE_FILES; do FEATURE_COUNT=$(( FEATURE_COUNT + 1 )); done
for f in $EPIC_FILES;    do EPIC_COUNT=$(( EPIC_COUNT + 1 ));    done

# ── Print summary and ask for confirmation ────────────────────────────────────
echo ""
echo "  PROJECT RESET"
echo "  ─────────────────────────────────────────────────────"
echo "  This will permanently delete:"
echo ""
echo "    Features ($FEATURES_DIR):"
if [ "$FEATURE_COUNT" -eq 0 ]; then
  echo "      (no .md files found)"
else
  for f in $FEATURE_FILES; do printf "      %s\n" "$(basename "$f")"; done
fi
echo ""
echo "    Epics ($EPICS_DIR):"
if [ "$EPIC_COUNT" -eq 0 ]; then
  echo "      (no .md files found)"
else
  for f in $EPIC_FILES; do printf "      %s\n" "$(basename "$f")"; done
fi
echo ""
echo "    Activity log: $LOG_FILE (content cleared, file kept)"
echo ""
echo "  The following are NOT touched:"
echo "    agents/  |  kb/templates/  |  scripts/"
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

# ── Delete feature files ──────────────────────────────────────────────────────
if [ "$FEATURE_COUNT" -gt 0 ]; then
  find "$FEATURES_DIR" -maxdepth 1 -name '*.md' -delete
  echo "  Deleted $FEATURE_COUNT feature file(s) from $FEATURES_DIR"
else
  echo "  Features: nothing to delete"
fi

# ── Delete epic files ─────────────────────────────────────────────────────────
if [ "$EPIC_COUNT" -gt 0 ]; then
  find "$EPICS_DIR" -maxdepth 1 -name '*.md' -delete
  echo "  Deleted $EPIC_COUNT epic file(s) from $EPICS_DIR"
else
  echo "  Epics: nothing to delete"
fi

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
