<!-- Issue-body template: paste as the implementation-plan issue body (label:
     implementation-plan), created as a sub-issue of the parent feature issue per §0 of
     write-requirements/SKILL.md. The issue title is the plan title; ownership
     (executing dev agent authors it, no lead approval gate) is governed by
     write-implementation-plan/SKILL.md. Update THIS issue body as the living
     document — never a markdown file. -->

# Lifecycle rules

- The plan is the FIRST step of every task, written BEFORE any code.
- **No approval gate**: the lead does NOT review/approve the plan before implementation.
  The plan is an AUDIT document: at task completion the lead MAY audit it (trail
  completeness, CodeScope findings, evidence) and reject the handoff if the audit fails.
- **Living document**: update the ISSUE BODY during development, not only at the end.
  Each change — a step done, a discovered integration point — is
  written back immediately (`gh api repos/{owner}/{repo}/issues/{PLAN_NUMBER} -X PATCH
  -f body=...`), so the issue doubles as the development history and the
  resume/reference source after a crash or handoff (§crash_resume_protocol in the lead
  profile). A material change to the plan itself (a step split, dropped, or re-scoped)
  gets a short issue comment (`gh api repos/{owner}/{repo}/issues/{PLAN_NUMBER}/comments
  -X POST -f body="..."`) — the comment history is the revisions log; no in-body
  revisions table.
- Never delete completed steps — mark them `DONE`; history is evidence.

# Objective

<One paragraph: which feature/task this plan implements, the business goal, and the
scope boundary. Reference the feature issue — do not copy it.>

# Code Analysis

Findings from analyzing the existing code BEFORE planning changes (use @codegraph;
run `codegraph status` first, fall back to grep/read if no `.codegraph` index):

| Area | Finding | Affects |
|---|---|---|
| <pattern/module — e.g. handler registration> | <how it works today, file:line> | <step #> |
| <similar implementation to mirror> | <path + what to reuse> | <step #> |
| <integration point / coupling / hotspot> | <contract, call chain> | <step #> |

# Development Plan — TODO/DONE Trail

The authoritative work list. One row per atomic step; update `Status` immediately after
each step completes (write-ahead trail — a final report alone is not completion evidence).

| # | Step (what changes) | Files to change | Action | Status | Output/Evidence |
|---|---|---|---|---|---|
| 1 | <e.g. add request validation to handler> | `src/<path>/handler.go` | Edit | TODO | <command result / diff summary> |
| 2 | <e.g. add unit tests for validation> | `src/<path>/handler_test.go` | Create | TODO | <coverage number> |
| 3 | <e.g. wire route + IAM grant> | `src/<stack>.ts`, `docs/architecture.md` | Edit | TODO | <synth exit 0> |

`Status` enum: `TODO` → `DOING` → `DONE` / `BLOCKED` (with reason) / `DROPPED`
(with reason — never silently delete a step).

# Testing Strategy

| Case | Input | Expected | Type | Step # |
|---|---|---|---|---|
| Success | <input> | <output/state> | unit | 1 |
| Failure | <invalid input> | <error behavior> | unit | 1 |
| Integration | <scenario> | <end-to-end result> | integration | 3 |

Target: ≥ 90 % branch coverage on new/changed code.

# Validation Commands

```bash
# Cheap format check FIRST — never let the QA gate be the first format check
npm run format        # or: go fmt ./...

# Tests / lint / build for this plan's scope
<test-command>
<lint-command>
<build-command>
```

Every command must exit with code 0. If containers were dispatched for this feature,
include the container run commands per §container_validation_mandate (lead profile).

# Acceptance Criteria

The plan is **done** when all of the following pass:

- [ ] Every step in the TODO/DONE trail is `DONE` (or `DROPPED` with a logged reason)
- [ ] All files listed in the trail exist in final state — zero unresolved placeholders
- [ ] Formatter ran on every touched file BEFORE any QA gate (§format_before_handoff)
- [ ] `<test-command>` passes with ≥ 90 % branch coverage
- [ ] All validation commands exit with code 0
- [ ] Session appended to the feature issue; issue state/labels reflect progress
- [ ] Material plan changes recorded as issue comments (the comment history is the
      revisions log)

# Notes

- <Open questions, assumptions, links to related plans/features>
