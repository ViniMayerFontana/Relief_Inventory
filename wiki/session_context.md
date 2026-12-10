---
purpose: Session bootstrap file. A "writer" agent updates this after every 5 interactions. Feed THIS to new agents instead of the full conversation history.
updated: 2026-07-18
rule: Max 250 tokens. Keep only the 3 most recent decisions. Regenerate with: bash scripts/compress-context.sh
---

# Session Context

## Current Work

| Field | Value |
|---|---|
| Current Epic | — |
| Current Feature | — |
| Active Agent | — |

## Decisions Made This Session

1. _(none yet)_

## Last Action

_(none yet — session just started)_

## Carry-Forward Blockers

_(none)_

---

> **Usage:** When triggering a new agent, inject this file + the specific Feature/Epic file for the task. Do not inject the full conversation history.
