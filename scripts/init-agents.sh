#!/usr/bin/env bash
# init-agents.sh
# Initializes the agent and context structure of a project:
#   1. Creates <target_dir>/.agents/{skills,agents}
#   2. Installs shared skills with `npx skills add` (SKILL_INSTALLS below;
#      skip with --skip-skills for an offline/structure-only run)
#   3. Copies the wiki's local skills (skills/) into <target_dir>/.agents/skills,
#      replacing existing files
#   4. Copies the agent profiles (agents/) into <target_dir>/.agents/agents,
#      replacing existing files
#   5. Prepares <target_dir>/.context: team.json, session_context.md,
#      and the standard kb/, logs/ subdirs (requirements are GitHub issues —
#      no requirements/ directory is created; see
#      skills/write-requirements/SKILL.md)
#
# Usage: bash scripts/init-agents.sh [options] [target_dir]
#   bash scripts/init-agents.sh                  init this repo (.agents + .context)
#   bash scripts/init-agents.sh ..               init ../.agents + ../.context
#   bash scripts/init-agents.sh --skip-skills    structure only, no npx installs
#   bash scripts/init-agents.sh --skills-only    only run the npx skill installs
#   bash scripts/init-agents.sh --global-skills  install npx skills globally
#                                                (~/<agent>/skills instead of the
#                                                project; no other setup runs)
#   bash scripts/init-agents.sh --skill-source owner/repo --skills-only
#                                                install extra skill sources
#                                                from the command line
#   bash scripts/init-agents.sh --help           show this help

set -euo pipefail

WIKI_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
AGENTS_SRC="$WIKI_ROOT/agents"
SKILLS_SRC="$WIKI_ROOT/skills"
TEAM_TEMPLATE="$WIKI_ROOT/skills/create-team/team.template.json"
SESSION_TEMPLATE="$WIKI_ROOT/skills/session-context/session_context.template.md"

# Skill registry installs (run from <target_dir>; `npx` + args, word-split on purpose)
SKILL_INSTALLS=(
  "skills add aws/agent-toolkit-for-aws/skills"
  "skills add https://github.com/mcollina/skills"
  "skills add https://github.com/samber/cc-skills-golang"
  "skills add https://github.com/TerminalSkills/skills/tree/main/skills/codegraph"
  "skills add https://github.com/vudovn/ag-kit/tree/main/.agents/skills/bash-linux"
  "skills add docker/skills"
  "skills add antfu/skills"
  "skills add openapi/openapi-skills"
  "skills add WH-2099/mermaid-skill"
  "skills add https://github.com/mgechev/skills-best-practices"
  "skills add mattpocock/skills"
  "skills add https://github.com/LambdaTest/agent-skills.git"
  "skills add trailofbits/skills --skill differential-review --skill sharp-edges"
  "skills add https://github.com/github/awesome-copilot"
  "skills add planetscale/database-skills"
  "skills add https://github.com/jeffallan/claude-skills --skill laravel-specialist"
)

usage() {
  cat <<'EOF'
Usage: bash scripts/init-agents.sh [target_dir]

Initializes the agent and context structure of <target_dir>
(default: this repository):
  1. Creates <target_dir>/.agents/{skills,agents}
  2. Installs shared skills with `npx skills add`
  3. Copies skills/ into <target_dir>/.agents/skills (replaces existing files)
  4. Copies agents/ into <target_dir>/.agents/agents (replaces existing files)
  5. Prepares <target_dir>/.context: team.json, session_context.md, kb/, logs/
     (requirements are GitHub issues — no requirements/ directory)

Options:
  --skip-skills    Skip the `npx` skill installs (structure only, no network)
  --skills-only    Only run the `npx` skill installs; skip the local skills/
                   and agents/ copies and the .context setup
  --global-skills  Install the `npx` skills into the user directory
                   (~/<agent>/skills/) instead of the project; implies
                   --skills-only
  --skill-source S Add an extra skill source to install (repeatable), e.g.
                   --skill-source owner/repo or
                   --skill-source 'https://github.com/me/skills --skill foo'
  -h, --help       Show this help and exit
EOF
}

SKIP_SKILLS=0
SKILLS_ONLY=0
GLOBAL_SKILLS=0
EXTRA_SOURCES=()
ARGS=()
while [[ $# -gt 0 ]]; do
  case "$1" in
    -h|--help)
      usage
      exit 0
      ;;
    --skip-skills)
      SKIP_SKILLS=1
      ;;
    --skills-only)
      SKILLS_ONLY=1
      ;;
    --global-skills)
      GLOBAL_SKILLS=1
      SKILLS_ONLY=1
      ;;
    --skill-source)
      shift
      if [[ $# -eq 0 || -z "${1:-}" ]]; then
        echo "ERROR: --skill-source requires a value" >&2
        usage >&2
        exit 2
      fi
      EXTRA_SOURCES+=("skills add $1")
      ;;
    --)
      shift
      break
      ;;
    -*)
      echo "ERROR: unknown option: $1" >&2
      usage >&2
      exit 2
      ;;
    *)
      ARGS+=("$1")
      ;;
  esac
  shift
done

TARGET_DIR="${ARGS[0]:-$WIKI_ROOT}"

if [[ ! -d "$TARGET_DIR" ]]; then
  echo "ERROR: target dir not found: $TARGET_DIR" >&2
  exit 1
fi
TARGET_DIR="$(cd "$TARGET_DIR" && pwd)"
AGENTS_DIR="$TARGET_DIR/.agents"
CONTEXT_DIR="$TARGET_DIR/.context"

for required in "$TEAM_TEMPLATE" "$SESSION_TEMPLATE"; do
  if [[ ! -f "$required" ]]; then
    echo "ERROR: required file not found: $required" >&2
    exit 1
  fi
done

if [[ "$SKILLS_ONLY" -eq 1 ]]; then
  echo "==> Skills-only mode: skipping .agents/.context setup"
else
  echo "==> Creating $AGENTS_DIR/{skills,agents} ..."
  mkdir -p "$AGENTS_DIR/skills" "$AGENTS_DIR/agents"
fi

FAILED_INSTALLS=()
INSTALLS=("${SKILL_INSTALLS[@]}" "${EXTRA_SOURCES[@]+${EXTRA_SOURCES[@]}}")
if [[ "$SKIP_SKILLS" -eq 1 ]]; then
  echo "==> Skipping npx skill installs (--skip-skills)"
else
  SCOPE_FLAG=""
  if [[ "$GLOBAL_SKILLS" -eq 1 ]]; then
    echo "==> Installing shared skills globally (${#INSTALLS[@]} sources) ..."
    SCOPE_FLAG="-g"
  else
    echo "==> Installing shared skills (${#INSTALLS[@]} sources) ..."
  fi
  for entry in "${INSTALLS[@]}"; do
    echo "---- npx $SCOPE_FLAG $entry"
    # intentional word splitting: each entry is a full npx command line
    if ! (cd "$TARGET_DIR" && npx $SCOPE_FLAG $entry); then
      echo "WARN: install failed: npx $SCOPE_FLAG $entry" >&2
      FAILED_INSTALLS+=("npx $SCOPE_FLAG $entry")
    fi
  done
fi

if [[ "$SKILLS_ONLY" -eq 1 ]]; then
  if (( ${#FAILED_INSTALLS[@]} > 0 )); then
    echo "==> Completed with ${#FAILED_INSTALLS[@]} failed skill install(s):" >&2
    printf '    - %s\n' "${FAILED_INSTALLS[@]}" >&2
    exit 1
  fi
  echo "==> Done. Skills installed."
  exit 0
fi

echo "==> Copying $SKILLS_SRC -> $AGENTS_DIR/skills ..."
cp -R "$SKILLS_SRC/." "$AGENTS_DIR/skills/"

echo "==> Copying $AGENTS_SRC -> $AGENTS_DIR/agents ..."
cp -R "$AGENTS_SRC/." "$AGENTS_DIR/agents/"

echo "==> Creating $CONTEXT_DIR ..."
mkdir -p "$CONTEXT_DIR/kb" \
         "$CONTEXT_DIR/logs"
echo "    (requirements are GitHub issues — no requirements/ directory; see skills/write-requirements/SKILL.md)"

if [[ -f "$CONTEXT_DIR/team.json" ]]; then
  echo "    $CONTEXT_DIR/team.json already exists — keeping it"
else
  echo "==> Copying team template -> $CONTEXT_DIR/team.json ..."
  cp "$TEAM_TEMPLATE" "$CONTEXT_DIR/team.json"
fi

if [[ -f "$CONTEXT_DIR/session_context.md" ]]; then
  echo "    $CONTEXT_DIR/session_context.md already exists — keeping it"
else
  echo "==> Copying session template -> $CONTEXT_DIR/session_context.md ..."
  cp "$SESSION_TEMPLATE" "$CONTEXT_DIR/session_context.md"
fi

if (( ${#FAILED_INSTALLS[@]} > 0 )); then
  echo "==> Completed with ${#FAILED_INSTALLS[@]} failed skill install(s):" >&2
  printf '    - %s\n' "${FAILED_INSTALLS[@]}" >&2
  exit 1
fi

echo "==> Done. Agents folder is ready at $AGENTS_DIR"
echo "==> Done. Context folder is ready at $CONTEXT_DIR"
