---
purpose: Active-only decisions for agent context injection. Feed THIS file to agents instead of scanning all ADRs in kb/decisions/.
updated: 2026-08-27
rule: When a new ADR is accepted, extract its final ruling into this file. When an ADR is superseded, remove or overwrite its entry here.
---

# Active Rules

These are the decisions currently in force. Agents must follow all of them. Historical reasoning is in the individual ADR files — do not load those unless you need to understand *why* a rule exists.

---

## Team Composition (source: kb/decisions/hiring-descriptions.default.md)

The PaperClipAI team is composed of the following roles. All agents must use the specified profile + skills:

| Role | Profile | Required Skills | Model |
|---|---|---|---|
| Senior Go Developer | `dev-go.profile.md` | `lambda-go.skill.md`, `ministack-deploy.skill.md` | deepseek-v4-flash |
| Senior Node.js Developer | `dev-nodejs.profile.md` | `lambda-nodejs.skill.md`, `ministack-deploy.skill.md` | deepseek-v4-flash |
| Senior Vue.js Developer | `dev-vueJS.profile.md` | `feature-contracts.skill.md`, `ministack-deploy.skill.md` | deepseek-v4-flash |
| Senior CDK DevOps Engineer | `devops-cdk.profile.md` | `devops-cdk-nodejs.skill.md`, `planck-cdk-package.skill.md`, `ministack-deploy.skill.md` | deepseek-v4-flash |
| Senior Tester | `tester.profile.md` | `tests-lambda-nodejs.skill.md`, `tests-lambda-go.skill.md`, `ministack-deploy.skill.md` | deepseek-v4-flash |
| CTO | `cto.profile.md` | `write-epics.skill.md`, `write-features.skill.md`, `architecture-document.skill.md`, `ministack-deploy.skill.md` | deepseek-v4-pro |
| Senior Prompt Engineer | `prompt-engineer.profile.md` | `prompt-engineering.skill.md`, `ministack-deploy.skill.md` | deepseek-v4-flash |

Work directory for all agents: `/usr/dev/bin/project/wiki-ai`

---

## Technology Constraints

- **Node.js runtime:** Node.js 25 (all Lambdas and CDK tooling)
- **Module system:** ES Modules only (`.mjs` extension, `"type": "module"` in `package.json`)
- **HTTP client:** Native `fetch` only — `axios` is **prohibited**
- **CDK constructs:** Raw AWS CDK v2 — do **not** import from `@planck-climate/planck-cdk`
- **Local AWS stack:** MiniStack (not LocalStack) — hostname `ministack`, health endpoint `/health`

---

## Wiki Conventions

- Requirements files for this wiki live under `wiki-requirements/`; for other ArchRef 2.0 projects use `requirements/`
- Only `cto` profile may create or modify FT-NNN and EP-NNN files
- Only `prompt-engineer` profile may modify any file under `agents/`
- ADRs are append-only — never edit an accepted ADR; supersede with a new one
- All prompts delivered to PaperClipAI must be fully self-contained (zero unresolved placeholders)
- Every API endpoint reference must include a `curl` example

---

## Context Injection Rules (Token Economy)

- Feed `logs/agent-state-cache.json` — not raw `logs/agent-activity.md`
- Feed `index.summary.json` — not raw `index.md` — open individual files only for IDs mentioned in the task
- Feed this file (`ACTIVE-RULES.md`) — not the full ADR history in `kb/decisions/`
- Feed `session_context.md` — not the full previous conversation
- Do **not** pre-load `kb/concepts/` — inject only the specific concept file requested by name
- Do **not** pre-load `kb/templates/` — the template structure is inlined in `write-features.skill.md` and `write-epics.skill.md`
