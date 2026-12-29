---
purpose: Session bootstrap file. A maintenance agent updates this after every 5-10 interactions. Use THIS when briefing new agents instead of the full conversation history.
updated: 2026-12-29
rule: Max 250 tokens. Keep only the 3-5 most recent decisions. Regenerate periodically to stay current.
---

# Session Context

## Current Work

| Field           | Value                                                   |
| --------------- | ------------------------------------------------------- |
| Current Epic    | "Dev environment baseline: Docker, package.json cleanup, full test run, Husky" — body staged, **NOT yet on GitHub** (403) |
| Current Feature | 4 feature bodies staged (Docker stack · package.json trim · full Pest run · Husky) — not yet on GitHub |
| Active Agent(s) | lead only — team registered in `.context/team.json`, nothing dispatched |

## Decisions Made This Session

1. Team = lead + prompt-engineer + dev-php + dev-vuejs + tester + code-reviewer; all `instructions` → `.agents/agents/*.md` (old `wiki/agents/` paths did not resolve).
2. Ownership: Docker stack → dev-php; full Pest run → tester (failures routed to dev-php); package.json trim → dev-vuejs; Husky → dev-vuejs, after the trim (shares `package.json`).
3. Issues are created by `/tmp/ri-issues/create.sh` (idempotent: labels → epic → 4 sub-issues + links) once the token can write.
4. Not switching off branch `11-integration-tests` (14 ahead of `main`) until the epic issue number exists — the epic branch is named from it.

## Last Action

2026-12-29 — `team.json` written + validated (6 agents); epic + 4 feature bodies and `create.sh` staged in `/tmp/ri-issues/`; `gh` issue/label creation returned 403.

## Carry-Forward Blockers

- **gh PAT is read-only for issues** on `ViniMayerFontana/Relief_Inventory` (needs `Issues: write` + `Pull requests: write`). Owner: user — rescope the fine-grained PAT or `gh auth login`; then run `bash /tmp/ri-issues/create.sh` (or ask @lead to).
- **Docker Compose v2 plugin missing** on the host (`docker: unknown command: docker compose`) — blocks the Docker-stack feature; host operation.

---

## Instructions for Agents

**When you receive this file:**

1. **Understand the context.** Read the Current Work section to understand the Epic, Feature, and progress so far.
2. **Know the decisions.** Review the decisions already made to avoid re-litigating choices and to maintain architectural consistency.
3. **Check blockers.** Address carry-forward blockers first; ask the user to unblock if you're stuck.
4. **Request the full scope.** When this is insufficient, ask for the specific Epic/Feature issue (`#NN`), do not demand the full conversation history.
5. **Keep it updated.** If you make a major decision or complete significant work, ask the maintainer to update this file so the next agent stays aligned.

> **For Maintainers:** After each agent completes or every 5-10 turns, update decisions, last action, and blockers. Keep the focus narrow and actionable.
