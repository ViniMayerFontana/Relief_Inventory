---
purpose: Session bootstrap file. A maintenance agent updates this after every 5-10 interactions. Use THIS when briefing new agents instead of the full conversation history.
updated: [YYYY-MM-DD]
rule: Max 250 tokens. Keep only the 3-5 most recent decisions. Regenerate periodically to stay current.
---

# Session Context

## Current Work

| Field           | Value                                                   |
| --------------- | ------------------------------------------------------- |
| Current Epic    | [issue #NNN] — [Epic title/description]                 |
| Current Feature | [issue #NNN] — [Feature description]                    |
| Active Agent(s) | [List assigned agent roles or none]                     |

## Decisions Made This Session

1. [First major decision and rationale]
2. [Second major decision and rationale]
3. [Third major decision and rationale]

## Last Action

[Date] — [Brief summary of recent work, completed tasks, or progress. Include relevant issue/PR links if applicable.]

## Carry-Forward Blockers

- [Blocker 1: description]
- [Blocker 2: description]
- _(none if unblocked)_

---

## Instructions for Agents

**When you receive this file:**

1. **Understand the context.** Read the Current Work section to understand the Epic, Feature, and progress so far.
2. **Know the decisions.** Review the decisions already made to avoid re-litigating choices and to maintain architectural consistency.
3. **Check blockers.** Address carry-forward blockers first; ask the user to unblock if you're stuck.
4. **Request the full scope.** When this is insufficient, ask for the specific Epic/Feature issue (`#NN`), do not demand the full conversation history.
5. **Keep it updated.** If you make a major decision or complete significant work, ask the maintainer to update this file so the next agent stays aligned.

> **For Maintainers:** After each agent completes or every 5-10 turns, update decisions, last action, and blockers. Keep the focus narrow and actionable.
