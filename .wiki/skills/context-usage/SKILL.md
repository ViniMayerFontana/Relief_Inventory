---
name: context-usage
version: 1.0.0
description: Layout, bootstrap order, read/write rules, and maintenance duties for the `.context/` project directory (team.json, session_context.md, kb/, logs/). Applies to every downstream project EXCEPT wiki-ai-v2, which uses its own repo layout. Entry skill for any agent working in a project with `.context/`.
source: custom
---

# Context Directory Skill (`context-usage`)

Every downstream project may keep its own execution context in a `.context/` directory
at the project root. This skill defines what lives there, how agents bootstrap from it,
and who maintains it.

**Scope rule:** this skill applies to all projects EXCEPT `wiki-ai-v2`. The wiki
repository itself never uses `.context/` — its requirements are GitHub issues
(`skills/write-requirements/SKILL.md`), its logs in `logs/`, and its harness context in
`profiles/dsh/context/`. In the wiki repo,
this skill is reference material for authoring and maintaining downstream `.context/` layouts.

## 1. Directory Layout

```
.context/
├── team.json            # default team registry for the @lead agent
├── session_context.md   # session bootstrap file (max 250 tokens)
├── kb/                  # project knowledge base
└── logs/                # project logs (agent-activity.md, append-only)

# No requirements/ directory: requirements are GitHub issues
# (epics / features / implementation plans / lessons-learned —
#  see skills/write-requirements/SKILL.md §0)
```

README.md is NOT part of `.context/`: the project root `README.md` still describes the
project. Never move that description into `.context/`.

Project requirements are GitHub issues, NOT files under `.wiki/` or `.context/`.
`.wiki/` (when present) is the read-only shared knowledge-base view; never create
project requirements in it.

## 2. File Reference

### 2.1 `team.json` — agent team registry

Default team for the @lead agent. Created in a new project from
`skills/create-team/team.template.json` (copy to `.context/team.json`, then customize;
procedure and schema: `skills/create-team/SKILL.md`).

Override semantics:

1. Load agents from the harness default registry (`agents/`) by default.
2. If `.context/team.json` exists, load and merge it — project settings take precedence
   over the default registry.
3. Each agent entry must have: `id`, `description`, `provider`, `model`,
   `permissionMode`, `allowDelegation`, `instructions` (path to profile file).

The `instructions` paths in a downstream `team.json` point into the wiki checkout
(`agents/<role>.md`), matching `team.template.json`.

Validation: `node scripts/validate-agents.mjs` in the wiki repo lints the default
registry; keep downstream `team.json` entries structurally identical so the same checks
apply.

### 2.2 `session_context.md` — session bootstrap

Compact context file, max 250 tokens, following
`skills/session-context/session_context.template.md`: Current Work (epic/feature/active agents),
last 3–5 decisions with rationale, Last Action, Carry-Forward Blockers. Read/update
workflow: `skills/session-context/SKILL.md`.

- Read it FIRST, before any other wiki or `.context/` action.
- Update it after every significant task and at least every 5–10 interactions.
- If it does not exist, create it from the template with empty defaults.

### 2.3 `kb/` — project knowledge base

Project-local concepts, decisions (ADRs), and tutorials. ADRs are append-only.
When the project also has a `.wiki/` symlink, read shared rules and concepts from
`.wiki/` and keep only project-specific knowledge in `.context/kb/`.

### 2.4 `logs/` — project logs

Append-only `logs/agent-activity.md` (one row per significant action). Never load the
raw log into context — read the session context instead.

### 2.5 Requirements are NOT in `.context/`

`.context/` has NO `requirements/` directory. Epics, features, implementation plans,
and lessons-learned are GitHub issues: epics are parent issues labeled `epic`;
features, implementation plans, and lessons-learned are its sub-issues labeled
`feature`, `implementation-plan`, `lesson-learned`. Creation uses the `github-issues`
skill from `https://github.com/github/awesome-copilot` — issue mechanics: §0 of
`skills/write-requirements/SKILL.md`; ownership and authoring
rules: `skills/write-requirements/SKILL.md` (features/epics: @lead only) and
`skills/write-implementation-plan/SKILL.md` (plans: executing dev agent) and
`skills/write-lessons-learned/SKILL.md` (lessons-learned: @lead).

Legacy pre-issue requirement files (in an old `requirements/` tree) are read-only
archive; do not migrate or extend them as part of unrelated tasks.

## 3. Bootstrap Order (per agent session)

1. `.context/session_context.md` — current work, decisions, blockers
2. `.context/team.json` — resolve the team; fall back to the default registry if absent
3. `README.md` (project root) — what the project is, environment, commands
4. `.context/logs/` — recent actions if needed (never the full activity log)
5. Only the specific requirement issue named in the task (`#NN`)

Never load: full agent-activity log, all ADRs, entire `kb/`, full conversation history.

## 4. Writing Rules

| Action | Rule |
|---|---|
| Create `.context/` in a new project | Copy `skills/create-team/team.template.json` → `.context/team.json`; create `session_context.md` from `skills/session-context/session_context.template.md`; create empty `kb/`, `logs/` subdirs (no `requirements/` — requirements are GitHub issues) |
| Session context | Update after significant work / every 5–10 interactions (max 250 tokens) |
| Activity log | Append `\| YYYY-MM-DD \| <agent> \| <action> \| <files> \|` after significant actions |
| Epics / features / lessons-learned | @lead authors as GitHub issues (see `skills/write-requirements/SKILL.md` §0/§1) |
| Implementation plans | Executing dev agent owns; update during development |
| ADRs in `.context/kb/decisions/` | Next `NNN`, status `proposed`, append-only |
| Root `README.md` | Human-maintained project description — agents never rewrite it as `.context/` content |

## 5. Maintenance Duties (every agent)

- Read `session_context.md` before starting; update it after significant work.
- Append to `logs/agent-activity.md` after significant actions.
- Keep `team.json` in sync when team composition changes (models, new roles).
- Never write project requirements into `.wiki/`; new requirements are GitHub issues
  (§0 of `skills/write-requirements/SKILL.md`).

## 6. Do Not

- Do NOT use `.context/` in the wiki-ai-v2 repository itself.
- Do NOT create project requirements under `.wiki/` or a root `requirements/` dir when
  `.context/` exists — use `.context/requirements/`.
- Do NOT move the project description out of the root `README.md` into `.context/`.
- Do NOT rename or split `team.json` (no other registry file inside `.context/`).
- Do NOT edit `kb/templates/**` for project-specific needs — copy and customize downstream.
- Do NOT load the raw activity log into context.
