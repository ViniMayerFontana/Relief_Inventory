# Startup Init Prompt Skill

Reusable skill for **Prompt Engineer** to create a fully self-contained PaperClipAI startup initialization prompt using the `kb/templates/startup-init.template.md` template.

---

## 1. When to Use This Skill

Use this skill when the user asks you to:
- "Create a new PaperClipAI startup"
- "Generate a startup initialization prompt"
- "Create a new project team"
- Any request involving creating a PaperClipAI startup from scratch

Do **not** use this skill when:
- The user already has a startup and just wants to hire additional members — use `kb/templates/hire.template.md` instead.
- The user wants to initialize an ArchRef project (CDK code generation) — use `archref-2_0.skill.md` instead.

---

## 2. Algorithm Overview

```
Step 1 → Read the template at kb/templates/startup-init.template.md
Step 2 → Ask the user for required inputs (description, work dir, team)
Step 3 → Fill the template frontmatter and team table with user answers
Step 4 → Remove rows for positions the user did NOT specify
Step 5 → Resolve the prompt section: replace <model> placeholders, remove unused team rows
Step 6 → Quality gate check
Step 7 → Deliver the final prompt
```

---

## 3. Step-by-Step Algorithm

### Step 1 — Read the Template

Open `kb/templates/startup-init.template.md` and read it fully. Understand the three sections:

| Section | Purpose |
|---|---|
| Frontmatter | `description` and `work dir` — filled by the user |
| Team table (user section) | User specifies which positions + which model |
| Prompt section (below `---`) | Generated PaperClipAI prompt with full team data |

### Step 2 — Ask the User for Inputs

Present the following questions to the user. Collect ALL answers before proceeding.

#### 2.1 Required Properties

| Question | Field | Example |
|---|---|---|
| What is the startup's goal or mission? | `description` | "Climate data integration platform" |
| What is the absolute work directory path? | `work dir` | `/usr/dev/bin/project/climate-gateway` |

#### 2.2 Team Members

Ask the user: **"Which team positions do you want, and what model for each?"**

Use this format for the user's answer. Example user input:

```
CTO: deepseek-v4-pro
Devops CDK: deepseek-v4-flash
Tester: deepseek-v4-flash
```

The user may:
- List positions with models as shown above
- Omit positions they do not need
- Specify a custom position not in the standard list

**CEO is always included by default** — do not ask about CEO.

#### 2.3 Blocking Questions

If the user provides incomplete information (missing description, no work dir, unclear team), output a **blocking question list**:

```
MISSING CONTEXT — cannot produce prompt yet.

1. [Specific question] — needed to determine [which field].
2. [Specific question] — needed to determine [which field].

Provide answers and I will generate the final prompt.
```

Do NOT proceed until all required inputs are resolved.

### Step 3 — Fill the Template Frontmatter

Write the user's `description` and `work dir` into the frontmatter of the template:

```yaml
---
description: <user's description>
work dir: <user's work dir>
---
```

### Step 4 — Process the Team Table

For each position the user specified:

1. Keep its row in the **Team** table (user section).
2. Replace `<model>` with the user's chosen model.
3. Keep the corresponding row in the **prompt section's `<team>` table**.
4. Replace `<model>` in the prompt section's team table with the chosen model.

For each position the user did **NOT** specify:

1. **Remove** its row from the **Team** table (user section).
2. **Remove** its row from the **prompt section's `<team>` table**.

**CEO row** — always keep in the prompt section's `<team>` table. CEO has no model field (it's a default member).

**Custom positions** — if the user specified a position not in the standard list, add a new row to both tables. The profile path must be determined:
- If it matches an existing profile in `agents/profiles/`, use that path.
- If it's genuinely new, note the missing profile as a risk in the final output.

#### Standard Position → Profile Mapping

| Position | Profile Path | Default Heartbeat | Default Skills |
|---|---|---|---|
| CTO | `${work_dir}/wiki/agents/profiles/CTO/cto.profile.md` | — | `${work_dir}/wiki/agents/skills/ez-workflow.skill.md` |
| Devops CDK | `${work_dir}/wiki/agents/profiles/devops-cdk/devops-cdk.profile.md` | `${work_dir}/wiki/agents/heartbeat/dev-senior.heartbeat.md` | `${work_dir}/wiki/agents/skills/ministack-deploy.skill.md` |
| Dev NodeJS | `${work_dir}/wiki/agents/profiles/dev-nodejs/dev-nodejs.profile.md` | `${work_dir}/wiki/agents/heartbeat/dev-senior.heartbeat.md` | — |
| Dev Go | `${work_dir}/wiki/agents/profiles/dev-go/dev-go.profile.md` | `${work_dir}/wiki/agents/heartbeat/dev-senior.heartbeat.md` | — |
| Dev VueJS | `${work_dir}/wiki/agents/profiles/dev-vueJS/dev-vueJS.profile.md` | `${work_dir}/wiki/agents/heartbeat/dev-senior.heartbeat.md` | — |
| Devops Docker | `${work_dir}/wiki/agents/profiles/devops-docker/devops-docker.profile.md` | — | — |
| Tester | `${work_dir}/wiki/agents/profiles/tester/tester.profile.md` | — | `${work_dir}/wiki/agents/skills/tests-e2e-ministack.skill.md` |

### Step 5 — Resolve the Prompt Section

After processing the team tables, replace all remaining placeholders in the prompt section:

| Placeholder | Replace With |
|---|---|
| `<description>` | User's description (from frontmatter) |
| `<work dir>` | User's work dir (from frontmatter) |
| `<model>` | User's chosen model for each remaining position |
| `${work_dir}` | The actual work dir path value |

> **Important:** The `${work_dir}` variable in the template should be resolved to the actual work dir value in the final prompt. PaperClipAI cannot resolve shell variables.

Validate that **zero** `<placeholder>` tags remain in the final prompt section.

### Step 6 — Quality Gate Checklist

Before delivering, verify every item:

- [ ] Frontmatter `description` is filled with user's answer — not `<...>` placeholder
- [ ] Frontmatter `work dir` is filled with user's answer — not `<...>` placeholder
- [ ] CEO is present in the prompt section's `<team>` table
- [ ] Only positions the user specified are in both team tables — unused rows removed
- [ ] Every remaining `<model>` placeholder is replaced with the user's chosen model
- [ ] `${work_dir}` is resolved to the actual path value in the prompt section
- [ ] Zero `<placeholder>`, `<model>`, or unresolved tags remain in the final output
- [ ] The prompt section (below `---`) is fully self-contained — PaperClipAI can execute without follow-up questions
- [ ] If a custom position was added, its profile path is valid or flagged as a risk

### Step 7 — Deliver the Final Prompt

Present to the user in this format:

---

**Context summary** — one paragraph stating what was understood (startup name, description, team size).

**Final prompt** — the complete filled-in prompt, ready to paste into PaperClipAI.

---

## 4. Team Table Cleanup Rules

Rules for determining which rows to keep/remove:

1. **CEO** — always kept, always in the prompt section. Never removed.
2. **Standard positions** (CTO, Devops CDK, Dev NodeJS, Dev Go, Dev VueJS, Devops Docker, Tester) — kept ONLY if the user explicitly named that position.
3. **Custom positions** — added if the user named a position not in the standard list.
4. **Removal** — when removing a row from the user-facing Team table, also remove the corresponding row from the prompt section's `<team>` table. Keep both tables in sync.

### Example: User specifies only "CTO: deepseek-v4-pro" and "Tester: deepseek-v4-flash"

**User-facing Team table** (after cleanup):
```
| Position | Model |
|---|---|
| CTO | deepseek-v4-pro |
| Tester | deepseek-v4-flash |
```

**Prompt section `<team>` table** (after cleanup):
```
| Position | Profile | Heartbeat | Skills | Model |
|---|---|---|---|---|
| CEO | ${work_dir}/wiki/agents/profiles/CEO/ceo.profile.md | — | ${work_dir}/wiki/agents/skills/wiki-usage.skill.md | — |
| CTO | ${work_dir}/wiki/agents/profiles/CTO/cto.profile.md | — | ${work_dir}/wiki/agents/skills/ez-workflow.skill.md | deepseek-v4-pro |
| Tester | ${work_dir}/wiki/agents/profiles/tester/tester.profile.md | — | ${work_dir}/wiki/agents/skills/tests-e2e-ministack.skill.md | deepseek-v4-flash |
```

---

## 5. Error Handling

| Situation | Action |
|---|---|
| User provides no description | Raise blocking question — cannot generate prompt |
| User provides no work dir | Raise blocking question — cannot resolve paths |
| User names a position not in the standard list | Add custom row; use best-guess profile path; flag in final output |
| User names a position that exists but with wrong spelling | Use fuzzy match against standard position names; ask to confirm if ambiguous |
| User provides a model name not in the acceptable list | Still use it — the model list is advisory. Do NOT block on unknown models |
| User says "all default models" | Map all standard positions with recommended defaults (CTO → deepseek-v4-pro, others → deepseek-v4-flash) |
