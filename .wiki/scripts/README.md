# scripts/ — Workspace Automation Scripts

## QA gate commands (`qa:node` / `qa:go`) — where they live

Profiles cite `qa:node` / `qa:go` as full QA gates (LL-001-E4). These scripts are
**declared in the downstream project's `package.json`** (e.g. `src/climate-harness/**`,
ArchRef 2.0 services), NOT in this repository's manifest — `wiki-ai-v2` is a knowledge
base and has no Go/CDK build. Dispatch preflight must verify the gate binaries
(`node`, `npm`, `go`, `golangci-lint`, …) exist in the target environment before
routing a task that runs them. Declared here as documented location rather than a
local script to keep this repo's manifest dependency-free.

## init-agents.sh — Initialize Agent and Context Structure

One-shot bootstrap for a project's agent environment:

```bash
bash scripts/init-agents.sh [target_dir]
```

1. Creates `<target_dir>/.agents/{skills,agents}`.
2. Installs the shared skill set with `npx skills add` (registry pinned in the
   `SKILL_INSTALLS` array in the script; a failed install warns but does not abort
   the rest).
3. Copies this repo's `skills/` (context-usage, create-team, session-context,
   write-requirements, …) into `<target_dir>/.agents/skills/`.
4. Copies this repo's `agents/` profiles into `<target_dir>/.agents/agents/`.
5. Prepares `<target_dir>/.context/` per `skills/context-usage/SKILL.md`:
   seeds `team.json` from
   `skills/create-team/team.template.json` and `session_context.md` from
   `skills/session-context/session_context.template.md` (existing files are kept),
   and creates the `kb/` and `logs/` subdirs. No `requirements/` directory:
   requirements are GitHub issues (see `skills/write-requirements/SKILL.md`).

Examples:

```bash
bash scripts/init-agents.sh                  # init this repo
bash scripts/init-agents.sh ..               # init ../.agents + ../.context
bash scripts/init-agents.sh --skip-skills    # structure only, no network installs
```

## validate-agents.mjs — Agent Profile Consistency Linter

Cheap consistency lint for the agent profile set (run before any profile/registry
change is reported done — extends the format-before-handoff gate, LL-001-E3).

```bash
node scripts/validate-agents.mjs
# or
npm run validate:agents
```

| Exit code | Meaning |
|---|---|
| `0` | Consistent — safe to hand off |
| `1` | Problems found (listed on stderr, one per line) |

### What it checks

1. **Registry** (profiles in `agents/`, `.context/team.json`): ids unique, required fields
   present, `instructions` paths exist, no unregistered/orphaned profiles.
2. **Stale conventions**: `@ceo`/`@cto`, PAPERCLIP, `status → in_review`,
   `buildbox.local`, docker-compose v1 CLI, DevOps Docker roster refs.
3. **Backticked repo paths** resolve (files only; illustrative `<x>`, `*`,
   `XXX/NNN` tokens exempt).
4. **README layout ↔ files**: `profiles/dsh/README.md` lists only existing profiles.
5. **Profile hygiene** (LL-001-E2/E3), scoped to `agents/`,
   `agents/`, `skills/`:
   - frontmatter `source:` present, and every repo path in it resolves
     (catches stale legacy `wiki/...` paths left by the requirements/profiles
     migration);
   - zero unresolved `<placeholder>` tokens (checked outside fenced code blocks
     and inline code);
   - XML section tags balanced (an opened `<section>` must be closed).

## Markdown Mermaid Validator (`npm run validate:md`)

Validates the ` ```mermaid ` fenced diagrams inside one or more Markdown files
(`.md`/`.mdx`), directories, or a diagram passed via stdin. Powered by the mermaid
skill's bundled tool — `.agents/skills/mermaid/scripts/mermaid-tool.mjs`, backed by
Mermaid v13 (no browser); rules and usage: `.agents/skills/mermaid/SKILL.md`.
Any agent validating Mermaid MUST follow that skill (workflow step 4: validate before
finishing).

### Usage

```bash
npm run validate:md -- <file.md> [more.md docs/]
printf 'flowchart LR\n  A --> B\n' | npm run validate:md -- -
```

| Exit code | Meaning | Output |
|---|---|---|
| `0` | All diagrams valid (or no diagrams found) | PASS lines + summary on stdout |
| `1` | Diagram syntax errors found (or warnings with `--strict`) | FAIL lines with exact Markdown line:col |
| `2` | Usage or I/O error | Message on stderr |

Extras: `--strict` fails on warnings too; `--json` emits a machine-readable report.
Rendering/extracting commands (`render`, `extract`, `types`) are documented in the skill.
