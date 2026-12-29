---
name: write-requirements
version: 3.1.0
description: Writing epic and feature requirements as GitHub issues — what each document is, who authors it, the issue/sub-issue hierarchy, templates, contract-level requirement format, binary acceptance criteria, and lifecycle. ALWAYS check .context/session_context.md first for current work and blockers.
source: custom (legacy: write-features.skill.md + write-epics.skill.md + feature-contracts.skill.md)
---

# Write Requirements Skill

**CRITICAL: Session Context First** — Before creating or updating any requirement
(epic or feature issue), read `.context/session_context.md` to understand current work,
prior decisions, and blockers. This prevents duplicate work, maintains alignment, and
unblocks dependency issues. If blockers prevent progress, ask the user to unblock first.

**Requirements are GitHub issues, not markdown files.** Every requirement is an issue in
the project's GitHub repository (resolve `owner/repo` with `git remote get-url origin`;
when the cwd is not that repo, pass `--repo owner/repo` to `gh`). The GitHub issue number
is the requirement's only identifier — no EP/FT/IP/LL prefixes. The hierarchy:

| Requirement | Issue | Label |
|---|---|---|
| Epic | parent issue | `epic` |
| Feature | sub-issue of the epic | `feature` |
| Implementation plan | sub-issue of the feature | `implementation-plan` |
| Lessons-learned | sub-issue of the epic | `lesson-learned` |

Parent/child relationships and metadata live in GitHub itself (sub-issue links, labels,
assignees, issue state) — never duplicated in file frontmatter, features arrays, or
on-disk registries.

**Issue creation MUST use the `github-issues` skill** from
`https://github.com/github/awesome-copilot` (installed at `.agents/skills/github-issues/`
by `scripts/init-agents.sh`). It owns the `gh api` create/link/label procedures (§0
below), the MCP read tools, and the label/dependency references. Issue bodies follow the
templates in this skill folder (`epic.template.md`, `feature.template.md`) — the
templates are the single source of truth for content. Do not create requirements as
markdown files anywhere — including `.context/` or any requirements tree. Legacy
on-disk requirement trees were removed; if old files are found, treat them as
read-only archive. `.wiki/` (when present) stays the shared knowledge-base view.

## 0. Issue mechanics

1. **Ensure labels exist** (idempotent, once per repo — label names match
   case-insensitively):
   ```bash
   gh label create "epic" --color D93F0B --description "Epic parent issue" --force
   gh label create "feature" --color 0E8A16 --description "Feature sub-issue" --force
   gh label create "implementation-plan" --color 1D76DB --description "Implementation plan sub-issue" --force
   gh label create "lesson-learned" --color FBCA04 --description "Lessons-learned sub-issue" --force
   ```
2. **Create the epic issue** — title from `epic.template.md`, body from the template,
   label `epic`:
   ```bash
   TITLE="Example epic title"
   gh api repos/{owner}/{repo}/issues -X POST \
     -f title="$TITLE" \
     -f body="$(cat epic-body.md)" \
     -f 'labels[]=epic' \
     --jq '{number, id, html_url}'
   ```
3. **Create the epic branch and check it out in the container** — the branch is
   created by whoever creates the epic (@lead), named after the issue, BEFORE any
   feature issue is written:
   ```bash
   git checkout main && git pull
   git switch -c "epic-42-user-preferences"
   ```
   (`epic-<issue#>-<slug>` — issue number + short kebab-case title.)
   Then switch the dev container to it so every feature, plan, and dev step lands on
   the epic branch (the repo directory is volume-mounted into the container):
   ```bash
   docker compose exec buildbox git switch "epic-42-user-preferences"
   docker compose exec buildbox git branch --show-current   # verify
   ```
   All feature sub-issues, plans, and development for the epic happen on this branch;
   it is pushed and turned into the epic PR at closure (§commit_and_pr_policy of
   `lead.md`).
4. **Create each child as a sub-issue and link it** — capture the numeric `.id`
   (NOT the issue number) and post it to the parent's `sub_issues` endpoint:
   ```bash
   CHILD_ID=$(gh api repos/{owner}/{repo}/issues -X POST \
     -f title="Example feature title" -f body="$(cat feature-body.md)" \
     -f 'labels[]=feature' --jq '.id')
   echo "{\"sub_issue_id\": $CHILD_ID}" | \
     gh api repos/{owner}/{repo}/issues/EPIC_ISSUE_NUMBER/sub_issues -X POST --input -
   ```
   `sub_issue_id` MUST be an integer — always `--input -`, never `-f` (a string value
   fails with 422).
5. Quote the whole `'labels[]=…'` pair: `[]` is a glob in zsh, so an unquoted
   `labels[]=feature` never reaches `gh`.
6. **Verify before reporting done** — every created issue MUST carry exactly one type
   label and the correct parent link:
   ```bash
   gh issue view 42 --json labels,parent --jq '{labels: [.labels[].name], parent: .parent.number}'
   ```
   A requirement issue without its type label (`epic` / `feature` /
   `implementation-plan` / `lesson-learned`) or without a parent link is INCOMPLETE —
   fix it (`gh issue edit 42 --add-label "feature"`) before reporting.
7. **Report** the issue URLs to the user and record the issue numbers in
   `.context/session_context.md` (and the wiki `index.md`, when one exists, as plain
   issue links — no prefix scheme).

**After completing any requirement update**, update `.context/session_context.md`:
1. Bump Current Epic/Feature to the new issue number
2. Add "Created feature issue #NN [title]" or "Updated issue #NN" as a decision
3. Update Last Action with date and brief summary

## 1. Document Ownership (who creates each doc)

| Document | Owner | Support | Template |
|---|---|---|---|
| Epic — parent issue, label `epic` | **@lead** (`agents/lead.md`) | @prompt-engineer may draft ON @lead's dispatch; lead reviews before persistence | `skills/write-requirements/epic.template.md` |
| Feature — sub-issue, label `feature` | **@lead** — EXCLUSIVELY | none | `skills/write-requirements/feature.template.md` |
| Lessons-learned — sub-issue, label `lesson-learned` | **@lead** (`agents/lead.md`) | @tech-leader may draft the post-epic review | `skills/write-lessons-learned/SKILL.md` |

- A **lessons-learned** issue is organizational learning; @lead authors/persists it
  (drafting may be delegated to @tech-leader per §post_epic_review in `lead.md`).

## 2. Feature vs Epic Decision

- An **epic** is a big requirement: it describes at HIGH LEVEL what the user wants —
  business goals, the child-feature registry, and acceptance gates. Leadership-level
  authorship.
- A **feature** is the TECHNICAL description of one part of an epic — the instruction
  set dev agents execute. It MAY be split across agents in sequence (e.g. Dev Lambda Go
  implements the Lambda → Tester executes QA); each split step keeps exactly one owner.
  Dev agents and @prompt-engineer never create feature issues — they consume them.

| Situation | Use |
|---|---|
| One deliverable, one sprint | Feature |
| ≥ 3 related features, multiple profiles, shared business goal | Epic |
| "Too big for one feature" | Split into features + epic |
| Sub-task of an existing feature | Requirement inside that feature's issue |

## 3. Feature Template (feature sub-issue)

Use [`feature.template.md`](./feature.template.md) — do not
copy examples into this skill; the template is the single source of truth.

On top of the template, when writing the feature issue:
- `Description` = business goal (the *why*), not the technical approach.
- `Functional Requirements` = imperative, testable sentences at contract level (see §5).
- `Acceptance Criteria` = binary, pass/fail — no "mostly done".
- Append a `# Sessions` section when implementation begins (§9 lifecycle).

Pre-creation checklist: does an issue with this title already exist
(`gh issue list --search`)? parent epic issue? epic branch created and checked out in
the container (§0.3 — no feature work without it)? lead profile (`agents/index.md`)? Link
the sub-issue to the epic immediately (§0.4) — the parent/child link IS the registry;
no separate feature list is maintained.

## 4. Epic Template (epic parent issue)

Use [`epic.template.md`](./epic.template.md) — do not
copy examples into this skill; the template is the single source of truth.

On top of the template, when writing the epic issue:
- `Goals` = 3–5 measurable outcomes, not tasks.
- `Acceptance Criteria` = all children done, no open blockers.

Child management: new feature → link it as a sub-issue of the epic (§0.4). All children
`done` → epic issue closed
(`gh api repos/{owner}/{repo}/issues/{EPIC_NUMBER} -X PATCH -f state=closed`) +
index update (plain `#NN` links, no prefix scheme).

## 5. Contract-Level Requirements (mandatory for handoff)

Format:
```
- [LAYER] [ACTION]: [TECHNICAL SPEC]
  - Input: …
  - Output 201: …
  - Error 409: { code: 'USER_EXISTS', message: '…' } — when …
```
Layers: `[API]`, `[DB]`, `[IAM]`, `[UI]`. Every table named
`${stage}-<name>-table`, every Lambda `${stage}-<name>`, every env var named +
Joi rule, every IAM grant explicit (no wildcards).

### 5a. `[DB]` Upsert/Refresh — Idempotency Triple (mandatory)

Every `[DB]` requirement with upsert or refresh semantics carries, on the same
requirement line, all three of:

- **Idempotency key** — the exact column set the write matches on
  (e.g. `key: (source, external_id)`). A re-run with the same input MUST produce the
  same single row — no duplicates.
- **Never-overwritten attributes** — fields a re-write must NOT clobber when the row
  already exists (e.g. `never-overwrite: createdAt, firstSeenAt, manualFlags`). Omit
  only when the upsert overwrites every column, and say so explicitly
  (`never-overwrite: none`).
- **Staleness guard** — the condition under which an existing row may be refreshed
  (e.g. `refresh only when fetchedAt < now() - 24h`, or `refresh only when
  source.updatedAt > row.updatedAt`). Omit only when every write refreshes
  unconditionally (`staleness guard: none — always refresh`).

| ❌ Business/implicit | ✅ Contract-level with the triple |
|---|---|
| "Keep the rates table up to date" | "[DB] upsert exchange rates: key `(base, quote)`; never-overwrite `firstFetchedAt`; staleness guard: refresh only when `fetchedAt < now() - 15min`" |

A `[DB]` upsert/refresh requirement missing any of the three is not handoff-ready —
@lead rejects it before dispatch (§issue_ownership).

| ❌ Business-level | ✅ Contract-level |
|---|---|
| "Create a user" | "POST /users — Cognito JWT — body `{email, role}` — 201 `{id, email, role, createdAt}` — 409 if exists" |
| "Make it fast" | "P99 < 300 ms under 100 RPS sustained" |

## 6. Acceptance Criteria — Binary Only

Each criterion pass/fail, testable without ambiguity, scoped to this feature.
E.g. "POST /users with duplicate email returns 409 `{ code: 'USER_EXISTS' }`";
"All handlers ≥ 90% branch coverage; `npm run qa:node` exits 0".

## 9. Lifecycle

`backlog → in-progress → done` (feature also `cancelled`), tracked via the issue state
plus labels. in-progress when the first session is appended (label/state update via
`gh issue edit {number} --add-label "in-progress"`); done only when all session steps
DONE and all criteria checked (then close the issue with
`gh api repos/{owner}/{repo}/issues/{number} -X PATCH -f state=closed`).
Update `index.md` status on every change.

### 9a. Lessons-Learned → Feature conversion

Findings in an accepted lessons-learned issue convert 1:1 into features — one feature
sub-issue per actionable finding:

1. **Who**: @lead authors the feature issues (§1 ownership); @prompt-engineer seals each
   finding's acceptance criteria and validation commands during decomposition.
2. **Source contract**: each finding must already sit under `Code Changes` or
   `Agent Changes`, and carry type (`fix` / `improvement`), horizon
   (`this-feature` / `next-features`), agent-to-update
   (`none` / `all` / specific agent), exact files, binary acceptance criteria, and
   validation commands (lessons-learned output contract — §4a of the prompt-engineering
   skill). A finding missing any of these goes back to the review, not into a feature.
3. **Mechanics**: create each feature as a sub-issue of the epic (§0.4, label
   `feature`) — body from `feature.template.md` with the description from the finding
   body, Requirements from `<files>`, Acceptance Criteria from `<acceptance-criteria>`,
   validation commands verbatim. Assign the finding's agent-to-update as the issue
   assignee (`none` → @lead routes to whoever owns the touched files).
4. **Traceability**: the feature issue references its source in the description —
   the epic issue link plus the finding anchor (`LL-<number>-X<anchor>`); the
   lessons-learned issue's Actions table gets the feature issue number (`#NN`) as its
   Target once created.
5. **Horizon routing**: `this-feature` findings convert before epic closure;
   `next-features` findings become backlog feature sub-issues routed into the next epic.

