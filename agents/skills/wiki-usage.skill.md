# Wiki Usage Skill

Reusable skill for any agent reading, writing, or navigating the project knowledge base.

---

## 1. Entry Point

Read in order before any action:

| # | File | Purpose |
|---|---|---|
| 1 | `AGENTS.md` | Rules, structure, naming — mandatory |
| 2 | `index.md` | ToC — find existing features/epics |
| 3 | `README.md` | Environment, deploy commands, endpoints |

Never skip step 1. Validate frontmatter (§6) before creating or editing any page.

---

## 1.1 Requirements Directory Rule

This wiki's own epics and features live under `wiki-requirements/`.
For downstream ArchRef 2.0 projects, use `requirements/`.

Detection: if the workspace root directory name is `wiki-ai`, set `{requirements_dir}` = `wiki-requirements`; otherwise set `{requirements_dir}` = `requirements`.

---

## 2. Directory Map

```
index.md              # ToC — update on every add/status change
kb/
├── concepts/         # <slug>.md — stable technical concepts
├── decisions/        # NNN-<slug>.md — ADRs, append-only
└── tutorials/        # Step-by-step guides
scripts/              # Utility scripts (reset-project.sh)
agents/
├── index.md          # Agent catalog
├── profiles/         # <role>.profile.md
└── skills/           # <skill>.skill.md
{requirements_dir}/         # wiki-requirements/ for wiki-ai, requirements/ for other projects
├── epics/            # EP-NNN-<name>.md
└── features/         # FT-NNN-<name>.md
logs/
└── agent-activity.md # Append-only

```

---

## 3. Reading Rules

### 3.1 Find a Feature
1. `index.md` → find FT-XXX row → follow link.
2. Read frontmatter: `status`, `assignee`, `epic`, `tags`.
3. If `epic` set → read `{requirements_dir}/epics/EP-NNN-<name>.md`.
4. Scroll to `# Sessions` for current progress.

### 3.2 Find a Session
Sessions live inside feature files — no separate IP files.

1. Open `{requirements_dir}/features/FT-NNN-<name>.md`.
2. Scroll to `# Sessions` → latest `## Session N`.
3. Continue from first `TODO` or `BLOCKED` step.
4. Read all `DONE` `Output` blocks before proceeding.

### 3.3 Find Profiles and Skills
1. `agents/index.md` — full catalog.
2. `agents/profiles/<role>.profile.md` — role rules.
3. `agents/skills/<skill>.skill.md` — reusable capabilities.

---

## 4. Writing Rules

### 4.1 New Feature
See `agents/skills/write-features.skill.md` §3 — the template is fully inlined there.
1. Next ID: highest `FT-NNN` in `{requirements_dir}/features/` + 1.
2. Use the structure from `write-features.skill.md` to create `{requirements_dir}/features/FT-NNN-<kebab>.md`.
3. Fill all frontmatter fields (§6) — no field blank.
4. Add row to `index.md` Features table.

### 4.2 New Epic
See `agents/skills/write-epics.skill.md` §3 — the template is fully inlined there.
1. Next ID: highest `EP-NNN` in `{requirements_dir}/epics/` + 1.
2. Use the structure from `write-epics.skill.md` to create `{requirements_dir}/epics/EP-NNN-<kebab>.md`.
3. Fill all frontmatter fields (§6).
4. Add row to `index.md` Epics section.

### 4.3 New ADR
1. Next ID: highest `NNN` in `kb/decisions/` + 1.
2. File: `kb/decisions/NNN-<kebab>.md`. Status: `proposed`.
3. Append-only — never edit an accepted ADR; supersede with a new one.

### 4.4 New Profile or Skill
- Profile → `agents/profiles/<role>.profile.md`
- Skill → `agents/skills/<skill>.skill.md`
- Add row to `agents/index.md` after creating.

### 4.5 Activity Log
Append one row to `logs/agent-activity.md` after any significant action:

```markdown
| YYYY-MM-DD | <agent/profile> | <action verb> | <files affected> |
```

---

## 5. Session Workflow

Append sessions directly to feature files. No separate IP files.

### 5.1 New Session Block

```markdown
# Sessions

## Session 1 — YYYY-MM-DD (agent: <model>)

### Objective
One paragraph — fully self-contained scope and done-state.

### Context Snapshot
- **Workspace root:** `<path>`
- **Relevant files:** `<path>` — purpose
- **Known blockers:** none

### Steps

#### Step 1 — [Name]
**Status:** `TODO`
**Touches:** `<file>`

Exact imperative instructions.

**Completion Criteria**
- [ ] criterion

**Output** *(fill in when done)*
```
Files created/modified: -
Commands run (exit codes): -
Decisions made: -
```
```

### 5.2 Completing a Step
1. Change `TODO` → `DONE`.
2. Fill `Output` block.
3. Update `updated` in frontmatter.
4. Do NOT advance to next step until this is saved.

### 5.3 Resuming
1. Open feature file → `# Sessions` → latest `## Session N`.
2. Continue from first `TODO`/`BLOCKED` step.
3. Read all `DONE` `Output` blocks first.
4. If session complete and more work needed → append `## Session N+1`.

---

## 6. Frontmatter Schemas

### Feature
```yaml
id: FT-NNN
title: <imperative noun phrase>
status: backlog | in-progress | done | cancelled
epic: EP-NNN          # omit if no parent
assignee: <profile>
created: YYYY-MM-DD
updated: YYYY-MM-DD
tags: [<keyword>, ...]  # 1–5 lowercase
```

### Epic
```yaml
id: EP-NNN
title: <string>
status: backlog | in-progress | done
features: [FT-NNN, ...]
created: YYYY-MM-DD
updated: YYYY-MM-DD
```

### ADR
```yaml
id: <NNN>
title: <string>
status: proposed | accepted | superseded | deprecated
date: YYYY-MM-DD
```

### Agent Profile
```yaml
role: <string>
skills: [<string>, ...]
qa-tools: [<string>, ...]
```

Rules: IDs zero-padded to 3 digits, never reused. `status` must match enum. Dates `YYYY-MM-DD`.

---

## 7. Naming Conventions

| Type | Pattern | Example |
|---|---|---|
| Feature | `FT-NNN-<kebab>.md` | `FT-009-user-export.md` |
| Epic | `EP-NNN-<kebab>.md` | `EP-002-auth-system.md` |
| ADR | `NNN-<kebab>.md` | `001-use-dynamodb.md` |
| Concept/Tutorial | `<kebab>.md` | `event-sourcing.md` |

---

## 8. Index Maintenance

Update `index.md` immediately after:

| Action | Update |
|---|---|
| Add feature | Row in Features table |
| Add epic | Row in Epics section |
| Status change | Update Status column |
| Delete page | Remove row (prefer `status: cancelled`) |

---

## 9. Immutability Rules

| Path | Rule |
|---|---|
| `kb/decisions/**` | Append-only. Never edit an accepted ADR. |
| `logs/agent-activity.md` | Append-only. Never edit existing rows. |
| `kb/templates/**` | Edit only to improve the template itself. |

---

## 10. Context Efficiency Rules (Token Economy)

These rules minimise the token footprint of every agent run. Follow them strictly.

### 10.1 Never Load These Files Directly Into Context

| File | Why it's a token trap | Use Instead |
|---|---|---|
| `logs/agent-activity.md` | Grows indefinitely (append-only) | `logs/agent-state-cache.json` |
| `index.md` | Full table of all epics/features | `index.summary.json` |
| `kb/decisions/*.md` (all ADRs) | Historical reasoning, not current rules | `kb/decisions/ACTIVE-RULES.md` |
| `kb/concepts/` (whole folder) | Concepts are stable, not always needed | Inject only the specific file requested by name |
| Full conversation history | Grows unboundedly between sessions | `session_context.md` |

### 10.2 Agent Bootstrap Order

When triggering any agent, inject context in this order — no more, no less:

1. `session_context.md` — current epic/feature/decisions/last action (≤ 250 tokens)
2. `logs/agent-state-cache.json` — last action per role (replaces full activity log)
3. `kb/decisions/ACTIVE-RULES.md` — active-only decisions (replaces all ADR files)
4. `index.summary.json` — lean ID/title/status index (replaces `index.md`)
5. The **specific** Feature or Epic file named in the task — and only that file

### 10.3 Lazy Loading Rules

- **Concepts:** only inject a `kb/concepts/<slug>.md` file when the task explicitly needs that concept by name. Never pre-load the folder.
- **Feature/Epic files:** only open a full file when its ID (`FT-NNN` / `EP-NNN`) appears in the user request or the current task step.
- **Profile + Skill files:** only load the profiles and skills assigned to the current task's agent role.

### 10.4 Maintaining the Lean Cache Files

After any task cycle that modifies `index.md` or `logs/agent-activity.md`, run:

```bash
bash scripts/compress-context.sh
```

This regenerates `index.summary.json` and `logs/agent-state-cache.json` from source truth.

### 10.5 session_context.md Update Rule

After every 5 agent interactions, a "writer" agent must overwrite `session_context.md` with:
- Current Epic and Feature IDs
- Last 3 decisions made in this session
- Last action taken
- Any carry-forward blockers

Maximum length: **250 tokens**. Truncate older decisions ruthlessly.

