---
name: write-lessons-learned
version: 2.1.0
description: Writing lessons-learned documents as GitHub sub-issues (label lesson-learned) — @lead authorship, tech-leader drafting support, executive summary first (succinct, objective, direct), findings contract (Code Changes vs Agent Changes), binary lessons with evidence, findings → feature conversion.
source: custom (extracted from write-requirements SKILL.md §1 ownership + kb templates)
---

# Write Lessons-Learned Skill

**CRITICAL: Session Context First** — before writing a lessons-learned document, read
the project's session context (`.context/session_context.md`; in `wiki-ai-v2`,
`logs/agent-activity.md`) to ground the retrospective in what actually happened.

## 1. What a lessons-learned document is

A **lessons-learned** document is organizational learning from a completed epic,
feature, or milestone: what went well, what went wrong, actionable lessons with evidence,
and a sealed findings backlog where every actionable finding converts 1:1 into a feature
sub-issue (`skills/write-requirements/SKILL.md` §9a).

**Lessons-learned documents are GitHub sub-issues, not markdown files.** The
lessons-learned issue is created as a sub-issue of the epic issue with the
`lesson-learned` label, using the `github-issues` skill from
`https://github.com/github/awesome-copilot` — the same create/link/label mechanics as
§0 of `skills/write-requirements/SKILL.md` (title = retrospective slug, `sub_issue_id`
posted with `--input -`, labels quoted). The GitHub issue number is the document's only
identifier — no LL prefixes. The body follows
[`lessons-learned.template.md`](./lessons-learned.template.md). The on-disk
`lessons-learned/` trees are read-only archives of pre-issue documents.

## 2. Document Ownership (who creates it)

| Document | Owner | Support | Template |
|---|---|---|---|
| Lessons-learned — sub-issue, label `lesson-learned` | **@lead** (`agents/lead.md`) | @tech-leader may draft the post-epic review (§post_epic_review in `lead.md`); lead reviews, verifies the contract, and signs off | [`lessons-learned.template.md`](./lessons-learned.template.md) |

- @lead authors/persists the document — a review that lives only in chat is lost.
- Dev agents and @prompt-engineer never author lessons-learned documents.

## 3. Executive Summary — MANDATORY, FIRST

The issue body MUST open with an **Executive Summary**:
the topics of the lessons learned, written **succinctly, objectively, and directly**
(de forma suscinta e objetiva e direta). One line per lesson — the short rule title plus
the rule itself; no narrative, no evidence detail (the detailed versions live in
`# Lessons Learned` and `# Findings` below). A reader must get every takeaway from the
summary alone, in under a minute.

```
# Executive Summary

- <Rule title> — <the rule, one direct sentence>
- <Rule title> — <the rule, one direct sentence>
```

The rest of the document elaborates each topic in detail. If a detailed section later
contradicts the summary, the summary is updated too — one lesson, one wording.

## 4. Template

Use [`lessons-learned.template.md`](./lessons-learned.template.md) — do not copy examples
into this skill; the template is the single source of truth.

On top of the template, when writing the issue body:
- `What Went Well` / `What Went Wrong` = concrete facts with evidence (metric, command,
  artifact); root causes, not symptoms.
- `Lessons Learned` = actionable rules, each tied to evidence from What Went Wrong.
- `Findings` = separated into `## Code Changes` (fix lands in repo artifacts) and
  `## Agent Changes` (fix lands in profiles/skills/orchestration rules); each finding
  follows the lessons-learned output contract (§4a of
  `skills/prompt-engineering/SKILL.md`) —
  exactly one section per finding, type + horizon classified, agent assigned, sealed
  with paths, binary criteria, and validation commands.
- **Agent Changes findings are extracted into a SEPARATE lessons-learned issue**
  (label `lesson-learned`, sub-issue of the same epic). The separate issue's
  Executive Summary lists only the agent rules; its Findings section contains only
  `## Agent Changes` entries. The two issues are cross-referenced in `# Related Issues`.
- `Actions` = concrete changes with owner and target date; the document never closes
  with open Actions — all dispatched or explicitly deferred.
- `Do NOT`: vague lessons, individual blame, unconverted findings at epic closure.

## 5. Artifact Locations

- The lesson-learned issue (label `lesson-learned`) is the canonical artifact — linked
  as a sub-issue of the epic issue.
- `index.md` (when the project has one) gets a row per lessons-learned issue on creation
  and status updates on change; issue state transitions mirror the lifecycle below.

## 6. Lifecycle

`draft → accepted → done` (also `cancelled`), tracked on the issue state plus labels.
`accepted` when @lead signs off the contract (§post_epic_review rule 9 in `lead.md`);
`done` when all Actions are dispatched/deferred and every finding is converted or routed
(`this-feature` findings convert BEFORE epic closure; `next-features` become backlog
feature sub-issues — `skills/write-requirements/SKILL.md` §9a). Update `index.md` on
every change; close the issue when `done`.
