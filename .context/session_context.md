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
3. gh issue creation is BLOCKED (PAT read-only) — user said **ignore gh / no push for now**. Bodies + `create.sh` stay staged in `/tmp/ri-issues/`.
4. buildbox ships a **bare php85** (no ext, no composer, no root). Fixed root-less: `~/php-ext` (apk fetch --cache-dir + Alpine conf.d as `PHP_INI_SCAN_DIR`) + Composer in `~/.local/bin`; `composer install` OK. Every shell must `source ~/php-ext/env.fish` (or `env.sh` for bash) first.
5. `test:integration` is NOT piped through ai-squeeze despite `CLAUDE.md` — fold into the package.json feature.

## Last Action

2026-12-29 — Fixed `npm run test:integration` autoload failure (vendor/ installed, 47 ext). Pest runs; Feature suite fails `SQLSTATE[HY000] [2002] Connection refused 127.0.0.1:3306` — no MariaDB reachable from this container.

## Carry-Forward Blockers

- **No MariaDB reachable** from buildbox (3306 closed on localhost/gateway) — tests need the Docker stack + a DB route into this container, or a root `apk add` of the same packages to make the toolchain permanent. Owner: user (host).
- **gh PAT read-only** for issues/PRs on `ViniMayerFontana/Relief_Inventory`; user deferred (no push for now).
- **Docker Compose v2 plugin missing** on the host — blocks `start:docker`; host operation.
- `~/.config` is root-owned → fish `conf.d` can't be created; `env.fish` must be sourced manually.

---

## Instructions for Agents

**When you receive this file:**

1. **Understand the context.** Read the Current Work section to understand the Epic, Feature, and progress so far.
2. **Know the decisions.** Review the decisions already made to avoid re-litigating choices and to maintain architectural consistency.
3. **Check blockers.** Address carry-forward blockers first; ask the user to unblock if you're stuck.
4. **Request the full scope.** When this is insufficient, ask for the specific Epic/Feature issue (`#NN`), do not demand the full conversation history.
5. **Keep it updated.** If you make a major decision or complete significant work, ask the maintainer to update this file so the next agent stays aligned.

> **For Maintainers:** After each agent completes or every 5-10 turns, update decisions, last action, and blockers. Keep the focus narrow and actionable.
