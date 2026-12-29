---
name: session-context
version: 1.0.0
description: Saving and using project session context — the three-phase workflow (read before starting, respect during, update after significant work), the 250-token bootstrap format from session_context.template.md, update triggers and schedule, wiki-ai-v2 exception, and troubleshooting.
source: custom (content absorbed into this skill from session_context.template.md and the since-deleted session-context-integration tutorial)
---

# Session Context Skill

**Purpose**: every agent briefs from compact persisted state, not from conversation
history. `.context/session_context.md` is the bootstrap file; requirement issues hold
the details; `logs/agent-activity.md` is the append-only timeline (never loaded as context).

## 1. Artifact Paths

- downstream projects with `.context/`: `.context/session_context.md`
- this wiki (`wiki-ai-v2`): NO `.context/` — use `logs/agent-activity.md` + the
  requirement issues (labels `epic` / `feature` / `implementation-plan` /
  `lesson-learned`) instead
- legacy projects without `.context/`: `profiles/dsh/context/session_context.md`

## 2. The Three-Phase Workflow

### Phase 1 — Read (BEFORE you start)

Mandatory in every task:

1. Read `.context/session_context.md`.
2. Extract: **Current Work** (active epic/feature issue numbers) · **Decisions Made** (last 3–5
   with rationale) · **Last Action** (date + summary) · **Carry-Forward Blockers**.
3. Blockers prevent progress → ask the user to unblock first.
4. Context conflicts with the user request → ask for clarification, don't assume.

### Phase 2 — Respect (DURING the task)

- Do not re-litigate choices documented in Decisions Made.
- Follow the architectural patterns from Current Work.
- Note new decisions as you make them, for the Phase 3 update.

### Phase 3 — Update (AFTER significant work)

Update after: creating/updating feature or epic issues · a major decision · completing a
substantial phase · resolving a blocker · **at least every 5–10 interactions**.

## 3. Format

Follow [`session_context.template.md`](./session_context.template.md) — the template is
the single source of truth. Frontmatter `updated` = today's date. Sections: Current Work
(Current Epic / Current Feature / Active Agent(s)) · Decisions Made This Session (3–5,
one sentence rationale each) · Last Action (YYYY-MM-DD + brief summary + issue/PR links)
· Carry-Forward Blockers (what blocks, why, who can unblock; "none" if unblocked).

If the file doesn't exist, create it from the template with empty defaults
(first session) — never leave a project without a session context file.

## 4. Hard Rules

- **Max 250 tokens** — bullets, not prose; compress obsolete decisions away.
- Compact state only: issue numbers + one-line decisions + pointers. Requirement issue
  bodies hold the details and are referenced, not copied.
- One lesson, one wording: when a decision changes, replace the old line.
- Never load the raw activity log or full conversation history as context — request the
  specific requirement issue (`#NN`) instead.

## 5. Troubleshooting

- **Context stale (> 10 turns of drift)** → regenerate from the template before proceeding.
- **Conflict with user request** → the user request takes precedence; state the conflict
  and ask ("context shows epic #5, you asked for feature #10 — abandon epic #5 or run parallel?").
- **Blocker discovered mid-task** → write it into Carry-Forward Blockers immediately.
