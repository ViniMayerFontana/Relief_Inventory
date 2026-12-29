---
name: prompt-engineering
version: 1.0.0
description: Canonical algorithm for producing fully self-contained DeepSeek/Copilot prompts — DeepSeek tuning rules, canonical template, quality gate, token economy, open questions protocol.
source: custom
---

# Prompt Engineering Skill

## 1. Core Principles

**Autonomy contract:** every prompt is a sealed instruction set — the orchestrator
cannot ask follow-up questions mid-run. Resolve every `<placeholder>` before handoff;
state assumptions explicitly; missing input → blocking questions BEFORE writing.

**Precision over brevity:** "return HTTP 422 with `{ code, message }` for all validation
errors", not "improve error handling".

**Instruction ordering** (DeepSeek processes top-to-bottom): Role+Objective → Project
Context → Functional Requirements → Technical Constraints → Files → Plan → Tests →
Validation Commands → Acceptance Criteria → Final Report Format.

## 2. DeepSeek-Specific Rules

1. **Chain-of-thought:** open with "Think step by step. First, outline your plan. Then
   implement." — only for reasoning-heavy tasks, not pure instruction-following.
2. **XML-style tags** for structure (`<objective>`, `<constraints>`, `<files>`, …) —
   more reliable than markdown headers alone.
3. **Few-shot:** one concise example per non-standard pattern; over-exemplifying
   inflates tokens without quality gain.
4. **Repeat the rule that must not be broken:** state hard gates in BOTH
   `<constraints>` and inline at the relevant step.
5. **Explicit negative instructions:** add a `Do NOT` block for known drift patterns.
6. **Closing confirmation request:** end with the structured final-report format
   (files, commands+exit codes, assumptions, risks).

## 3. Construction Workflow

1. **Gather context** — feature issue, AWS services, runtime constraints, repo tree,
   env files, npm scripts, profiles. Missing input → blocking question list.
2. **Decompose** into atomic deliverables with dependency order.
3. **Draft** with the canonical template; fill every field; zero placeholders.
4. **Quality gate** (§5) before handoff.
5. **Deliver** — Copilot Chat: paste directly, confirm workspace mounted. DeepSeek API:
   send as `user` message (no system prompt needed if role is stated in body).
   Over 4,000 tokens → split into sequenced sub-prompts with explicit state handoff.

## 4. Canonical Template

```
<role> You are an AWS CDK implementation agent.
Think step by step before writing any code. First, outline your plan. Then implement it. </role>

<objective> [One paragraph, fully self-contained, no placeholders.] </objective>

<project_context> Stack name · Runtime (Node.js 25 .mjs / Go 1.24 PROVIDED_AL2023) ·
Workspace root · Active env file · CDK naming ${stage}-${name}${suffix} ·
Key existing paths </project_context>

<functional_requirements> 1. … 2. … </functional_requirements>

<technical_constraints> raw CDK v2 only (no @planck-climate/planck-cdk) ·
naming ${stage}-${name}${suffix} · ≤ 400 lines/file · inline comments ·
Joi validation · least-privilege IAM </technical_constraints>

<do_not> import planck-cdk · leave placeholders · console.log in handlers ·
exceed 400 lines · files without header comments </do_not>

<files> 1. [path] — [purpose] </files>

<implementation_plan> 1. … 2. … </implementation_plan>

<testing_requirements> tests for all new behavior · success + failure paths ·
≥ 90% branch coverage · run from src/ </testing_requirements>

<validation_commands> npm run qa:node / qa:go / cdk:run:stack · npm audit
(from src/) </validation_commands>

<acceptance_criteria> [objective, measurable] </acceptance_criteria>

<final_report_format> files · commands + exit codes · assumptions · risks
</final_report_format>
```

### 4a. Lessons-Learned Output Contract (post-epic review prompts)

When the prompt's deliverable is a lessons-learned document (post-epic review —
§post_epic_review of `lead.md`), findings are separated into `## Code Changes` and
`## Agent Changes` sections (by where the fix lands), and every finding MUST carry the
full contract so each one converts 1:1 into a `feature`-labeled sub-issue without edits:

```
### F-X<anchor> — <title> (fix|improvement, this-feature|next-features)

<agent-to-update>: none | all | <specific-agent-id>
<files>: exact repo paths the finding touches
<acceptance-criteria>: binary checkboxes, each independently verifiable
<validation-commands>: exact commands proving each criterion
```

- Exactly one section per finding (rule 5 of §post_epic_review); classify every
  finding (rule 7) and seal it (rule 8).
- `<agent-to-update>: all` means the rule must be inlined into every agent profile
  (DSH self-contained pattern: shared knowledge is copied, not referenced).
- Template: `skills/write-lessons-learned/lessons-learned.template.md`; lifecycle + findings → features
  conversion: `skills/write-requirements/SKILL.md` §9/§9a (findings convert into
  `feature`-labeled sub-issues).

## 5. Quality Gate

- [ ] Zero unresolved placeholders
- [ ] Exact file paths for every deliverable
- [ ] Resource naming convention stated
- [ ] Env vars listed by name; IAM actions + ARNs stated
- [ ] Test expectations (success + failure, ≥ 90% branch)
- [ ] Inline comments + 400-line cap stated
- [ ] Correct npm scripts
- [ ] Objective acceptance criteria
- [ ] `Do NOT` block covers known drift patterns
- [ ] Final report format requested
- [ ] Under 4,000 tokens

## 6. Token Economy

No preamble. No recap. Reference, don't copy. Lists over prose. One definition per
constraint (inline "→ constraint 1"). No courtesy filler. Abbreviate repeated terms
(define once). Cut boilerplate the orchestrator already knows.

Budgets: Lambda+tests 800–1,200 · stack+2 Lambdas 1,500–2,500 · full feature
3,000–4,000 · over 4,000 → split ("Sub-prompt 2 of 3 — assumes sub-prompt 1 complete;
these files now exist: [list]").

## 7. Open Questions Protocol

```
MISSING CONTEXT — cannot produce prompt yet.
1. [Question] — needed to determine [which files / IAM policy / env var].
Provide answers and I will generate the final prompt.
```

Never silently embed unresolved assumptions as comments or TODOs.
