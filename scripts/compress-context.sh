#!/usr/bin/env bash
# compress-context.sh
# Regenerates the lean context files from source-of-truth wiki files.
# Run at the end of every task cycle, or whenever index.md / agent-activity.md changes.
#
# Usage: bash scripts/compress-context.sh [requirements_dir]
#   requirements_dir defaults to "wiki-requirements" when run inside wiki-ai, else "requirements"

set -euo pipefail

WIKI_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
REPO_NAME="$(basename "$WIKI_ROOT")"

if [[ "${1:-}" != "" ]]; then
  REQ_DIR="$1"
elif [[ "$REPO_NAME" == "wiki-ai" ]]; then
  REQ_DIR="wiki-requirements"
else
  REQ_DIR="requirements"
fi

echo "==> Wiki root : $WIKI_ROOT"
echo "==> Req dir   : $REQ_DIR"

# ---------------------------------------------------------------------------
# 1. Rebuild index.summary.json
# ---------------------------------------------------------------------------
echo "==> Rebuilding index.summary.json ..."

EPICS_JSON="[]"
FEATURES_JSON="[]"
ACTIVE_IDS="[]"

# Parse epics
while IFS= read -r line; do
  if [[ "$line" =~ ^\|[[:space:]]*(EP-[0-9]{3})[[:space:]]*\|([^|]+)\|([^|]+)\| ]]; then
    id="${BASH_REMATCH[1]}"
    title="$(echo "${BASH_REMATCH[2]}" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')"
    status="$(echo "${BASH_REMATCH[3]}" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')"
    entry="{\"id\":\"$id\",\"title\":\"$title\",\"status\":\"$status\"}"
    EPICS_JSON="$(echo "$EPICS_JSON" | sed 's/]$//')"
    if [[ "$EPICS_JSON" == "[" ]]; then
      EPICS_JSON="[$entry]"
    else
      EPICS_JSON="${EPICS_JSON},$entry]"
    fi
    if [[ "$status" != "done" && "$status" != "cancelled" ]]; then
      ACTIVE_IDS="$(echo "$ACTIVE_IDS" | sed 's/]$//')"
      if [[ "$ACTIVE_IDS" == "[" ]]; then
        ACTIVE_IDS="[\"$id\"]"
      else
        ACTIVE_IDS="${ACTIVE_IDS},\"$id\"]"
      fi
    fi
  fi
done < "$WIKI_ROOT/index.md"

# Parse features
while IFS= read -r line; do
  if [[ "$line" =~ ^\|[[:space:]]*(FT-[0-9]{3})[[:space:]]*\|([^|]+)\|([^|]+)\| ]]; then
    id="${BASH_REMATCH[1]}"
    title="$(echo "${BASH_REMATCH[2]}" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')"
    status="$(echo "${BASH_REMATCH[3]}" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')"
    entry="{\"id\":\"$id\",\"title\":\"$title\",\"status\":\"$status\"}"
    FEATURES_JSON="$(echo "$FEATURES_JSON" | sed 's/]$//')"
    if [[ "$FEATURES_JSON" == "[" ]]; then
      FEATURES_JSON="[$entry]"
    else
      FEATURES_JSON="${FEATURES_JSON},$entry]"
    fi
    if [[ "$status" != "done" && "$status" != "cancelled" ]]; then
      ACTIVE_IDS="$(echo "$ACTIVE_IDS" | sed 's/]$//')"
      if [[ "$ACTIVE_IDS" == "[" ]]; then
        ACTIVE_IDS="[\"$id\"]"
      else
        ACTIVE_IDS="${ACTIVE_IDS},\"$id\"]"
      fi
    fi
  fi
done < "$WIKI_ROOT/index.md"

TODAY="$(date +%Y-%m-%d)"
cat > "$WIKI_ROOT/index.summary.json" <<EOF
{
  "_meta": {
    "purpose": "Lean 3-field index. Feed THIS to agents for navigation. Open full index.md or individual files only when an ID is directly referenced in the task.",
    "updated": "$TODAY",
    "rule": "Regenerate with: bash scripts/compress-context.sh",
    "active_ids": $ACTIVE_IDS
  },
  "epics": $EPICS_JSON,
  "features": $FEATURES_JSON
}
EOF

echo "    Written: index.summary.json (active: $ACTIVE_IDS)"

# ---------------------------------------------------------------------------
# 2. Rebuild logs/agent-state-cache.json
# ---------------------------------------------------------------------------
echo "==> Rebuilding logs/agent-state-cache.json ..."

LOG_FILE="$WIKI_ROOT/logs/agent-activity.md"
CACHE_FILE="$WIKI_ROOT/logs/agent-state-cache.json"

# Extract last row per unique agent role from the pipe-delimited log table
# Format: | date | agent | action | files |
declare -A LAST_ENTRY
declare -A LAST_DATE
declare -A LAST_ACTION
declare -A LAST_FILES

while IFS='|' read -r _ date agent action files _; do
  date="$(echo "$date" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')"
  agent="$(echo "$agent" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')"
  action="$(echo "$action" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')"
  files="$(echo "$files" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')"
  # Skip header rows and dividers
  [[ "$date" =~ ^[-=]+ ]] && continue
  [[ "$date" == "Date" ]] && continue
  [[ -z "$agent" ]] && continue
  LAST_DATE["$agent"]="$date"
  LAST_ACTION["$agent"]="$action"
  LAST_FILES["$agent"]="$files"
done < "$LOG_FILE"

# Build JSON array
AGENTS_JSON="["
first=true
for agent in "${!LAST_DATE[@]}"; do
  files_escaped="${LAST_FILES[$agent]//\"/\\\"}"
  entry="{\"agent\":\"$agent\",\"last_date\":\"${LAST_DATE[$agent]}\",\"last_action\":\"${LAST_ACTION[$agent]}\",\"summary\":\"${files_escaped:0:200}\",\"blocker\":null}"
  if [[ "$first" == true ]]; then
    AGENTS_JSON="${AGENTS_JSON}${entry}"
    first=false
  else
    AGENTS_JSON="${AGENTS_JSON},${entry}"
  fi
done
AGENTS_JSON="${AGENTS_JSON}]"

cat > "$CACHE_FILE" <<EOF
{
  "_meta": {
    "purpose": "Compact last-interaction summary per agent role. Feed THIS file to agents instead of logs/agent-activity.md.",
    "updated": "$TODAY",
    "rule": "Never put raw agent-activity.md into context. Read this file. Regenerate with: bash scripts/compress-context.sh"
  },
  "agents": $AGENTS_JSON
}
EOF

echo "    Written: logs/agent-state-cache.json"

# ---------------------------------------------------------------------------
# 3. Print active IDs for quick reference
# ---------------------------------------------------------------------------
echo ""
echo "==> Active IDs (status != done/cancelled):"
grep -hE "^\|[[:space:]]*(EP|FT)-[0-9]{3}" "$WIKI_ROOT/index.md" \
  | grep -v "done\|cancelled" \
  | awk -F'|' '{gsub(/^[[:space:]]+|[[:space:]]+$/, "", $2); print "   ", $2}' \
  || echo "    (none)"

echo ""
echo "==> Done. Context files are up to date."
