---
name: write-implementation-plan
version: 2.1.0
description: Writing implementation/test plans as GitHub sub-issues (label implementation-plan) — dev-agent authorship, no approval gate, living TODO/DONE trail, comment-based revision history, audit rules. The plan is the FIRST step of every dev/test task, written BEFORE any code.
source: custom (extracted from write-requirements SKILL.md §10)
---

# Write Implementation Plan Skill

**CRITICAL: Session Context First** — before writing a plan, read the project's session
context (`.context/session_context.md`; in `wiki-ai-v2`, `logs/agent-activity.md`) to
understand current work, prior decisions, and blockers.

## 1. What an implementation plan is

An **implementation plan** is the executing agent's plan for one dev/test task: code
analysis, an atomic TODO/DONE work trail, testing strategy, and validation commands.
Tester-authored plans covering a QA task use the same template (often called a "test
plan"). Task-level work outside a feature is a plan sub-issue of the epic instead,
with the task slug in the title.

**Plans are GitHub sub-issues, not markdown files.** The plan issue is created as a
sub-issue of the parent feature issue with the `implementation-plan` label, using the
`github-issues` skill from `https://github.com/github/awesome-copilot` — the same
create/link/label mechanics as §0 of `skills/write-requirements/SKILL.md` (title =
plan slug, `sub_issue_id` posted with `--input -`, labels quoted). The GitHub issue
number is the plan's only identifier — no IP/FT prefixes. The body follows
[`implementation-plan.template.md`](./implementation-plan.template.md). The
on-disk `implementation-plans/` trees are read-only archives of pre-issue plans.

## 2. Document Ownership (who creates it)

| Document | Owner | Support | Template |
|---|---|---|---|
| Implementation plan — sub-issue, label `implementation-plan` | **executing dev agent** (dev-lambda-go, dev-lambda-nodejs, dev-nodejs, dev-vuejs, devops-cdk, tester) | @lead audits at task completion | [`implementation-plan.template.md`](./implementation-plan.template.md) |

Authorship rules (lifecycle rules also live at the top of the template body):

- The plan is the agent's **FIRST step, written BEFORE any code** — **no lead approval
  gate**. After writing it, the agent proceeds straight to implementation.
- **Audit document**: at task completion @lead MAY audit it (trail completeness,
  @codegraph findings, per-step evidence) and reject the handoff if the audit fails.
- **Living document**: update DURING development — every step status change or discovered
  integration point is written back to the issue body immediately
  (`gh api repos/{owner}/{repo}/issues/{PLAN_NUMBER} -X PATCH -f body=...`),
  so the issue doubles as development history and the resume/reference after a crash or
  handoff (§crash_resume_protocol in `lead.md`). A material plan change (step split,
  dropped, or re-scoped) gets a short issue comment — the comment history is the
  revisions log; no in-body revisions table.
- Never delete completed steps — mark `DONE`/`DROPPED` (with reason); history is evidence.

## 3. Template

Use [`implementation-plan.template.md`](./implementation-plan.template.md) — do not copy
examples into this skill; the template is the single source of truth.

On top of the template, when writing the plan issue body:
- `Code Analysis` = @codegraph findings first (`codegraph status`; fall back to
  grep/read if no `.codegraph` index — record that fallback in the plan).
- `Development Plan` = one atomic step per row, each with exact files to change; update
  `Status` immediately after each step (write-ahead trail — a final report alone is not
  completion evidence).
- `Testing Strategy` = success AND failure cases, target ≥ 90 % branch coverage.
- `Validation Commands` = cheap format check FIRST, never let the QA gate be the first
  format check (§format_before_handoff).

## 4. Lead Dispatch Contract

When @lead assigns a dev/test task the dispatch prompt MUST include:
1. "Create a development plan as your FIRST step (before implementation)" — following
   this skill and its template, created as a `implementation-plan`-labeled sub-issue of
   the parent feature issue.
2. Mandate @codegraph: "analyze [task-specific patterns] and include findings in your plan".
3. The incremental TODO/DONE session trail rule (§crash_resume_protocol) — the trail
   lives on the plan issue body.
4. The format-before-handoff rule (§format_before_handoff).
Exception: dev-nodejs (dev-stack fix specialist) is agile — no plan unless @lead asks.
