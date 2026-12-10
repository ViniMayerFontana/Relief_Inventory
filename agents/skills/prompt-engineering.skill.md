# Prompt Engineering Skill

Reusable skill for agents that produce implementation prompts targeting PaperClipAI or other autonomous AI orchestrators.  
Includes DeepSeek-specific tuning rules.

---

## 1. Core Principles

### 1.1 Autonomy Contract
Every prompt delivered to an orchestrator must be **fully self-contained**.  
The orchestrator cannot ask follow-up questions mid-run. Treat each prompt as a sealed instruction set.

- Resolve every `<placeholder>` before handing off.
- State all assumptions explicitly inside the prompt body.
- If a required input is missing, surface it as a blocking question **before** writing the prompt — never embed it as a TODO inside the output.

### 1.2 Precision Over Brevity
Vague instructions produce vague output. Prefer explicit, measurable directives:

| ❌ Avoid | ✅ Use instead |
|---|---|
| "improve error handling" | "return HTTP 422 with `{ code, message }` for all validation errors" |
| "optimize the Lambda" | "reduce cold start under 300 ms by removing unused imports" |
| "handle edge cases" | "if `userId` is null or empty string, return 400 before calling DynamoDB" |

### 1.3 Instruction Ordering
Orchestrators process prompts top-to-bottom. Order matters:

1. Role + Objective (what and why)
2. Project Context (environment, paths, constraints)
3. Functional Requirements (what to build)
4. Technical Constraints (how to build it)
5. Files to Create/Edit (exact paths)
6. Step-by-Step Plan (execution order)
7. Tests (coverage expectations)
8. Validation Commands (how to verify)
9. Acceptance Criteria (definition of done)
10. Final Report Format (what to return)

---

## 2. DeepSeek-Specific Rules

DeepSeek models (R1, V3, Coder variants) have distinct behaviors that require specific prompt adaptations.

### 2.1 Activate Chain-of-Thought Explicitly
DeepSeek-R1 and reasoning variants benefit from explicit thinking cues. Open the prompt with:

```
Think step by step before writing any code.
First, outline your plan. Then implement it.
```

Do **not** use this for pure instruction-following tasks where you want a direct output — it increases verbosity unnecessarily.

### 2.2 Use XML-Style Tags for Structure
DeepSeek follows tagged sections more reliably than markdown headers alone. Wrap critical sections:

```xml
<objective>
  Create a Cognito post-confirmation Lambda trigger that writes the new user to DynamoDB.
</objective>

<constraints>
  1. Node.js 25, ES Modules (.mjs only)
  2. Table name from env var USER_TABLE
  3. IAM: PutItem only on the specific table ARN
</constraints>

<files>
  - src/archref/lambdas/auth/postConfirmation.mjs
</files>
```

### 2.3 Few-Shot Examples for Patterns
When the project uses non-standard patterns (CDK naming convention, handler conventions), include one concise example:

```
// Pattern: Lambda handler conventions
// createUser.mjs           — handler entry point: Joi validation + HTTP response
// createUserValidator.mjs  — Joi schemas for input validation
```

One example per pattern is enough. Over-exemplifying inflates token cost without quality gain.

### 2.4 Repeat the Constraint That Must Not Be Broken
For hard gates, state the rule in **both** the constraints section and inline in the relevant step:

```
Step 3 — Create the CDK construct.
CONSTRAINT: Do NOT import from @planck-climate/planck-cdk. Use raw AWS CDK v2 constructs only.
```

> See [`planck-cdk-package.skill.md`](../skills/planck-cdk-package.skill.md) for a full migration guide if the constraint involves `@planck-climate/planck-cdk`.

### 2.5 Explicit Negative Instructions
DeepSeek responds well to explicit prohibitions. Add a `Do NOT` block for common drift patterns:

```
Do NOT:
- Import from `@planck-climate/planck-cdk` (see [`planck-cdk-package.skill.md`](../skills/planck-cdk-package.skill.md) for migration guide)
- Add console.log in production Lambda handlers (use structured logger)
- Create Lambda handlers longer than 50 lines — extract logic into focused modules
- Leave <placeholder> values unresolved
```

### 2.6 Closing Confirmation Request
End every DeepSeek prompt with a structured output request so the model reports back in a predictable format:

```
When done, respond with:
1. Files created or modified (path + one-line summary).
2. Commands run and their exit codes.
3. Any assumption made that was not stated in this prompt.
4. Risks or follow-up tasks.
```

---

## 3. Prompt Construction Workflow

### Step 1 — Gather Context
Collect before writing anything:

| Input | Where to find it |
|---|---|
| Business goal | Feature file (`{requirements_dir}/features/FT-XXX`) — see §1.1 for `{requirements_dir}` resolution |
| AWS services needed | Feature + existing stack files |
| Runtime constraints | `agents/skills/devops-reference-implementation-notes.skill.md` |
| Repo structure | `src/` tree |
| Env vars required | `env/*.env` files |
| Available npm scripts | `package.json` and `src/package.json` |
| Active profiles | `agents/profiles/` |

If any input is missing, raise a **blocking question list** before proceeding.

### Step 2 — Decompose Into Tasks
Break the feature into atomic deliverables with a dependency order. Each deliverable maps to one or more files.

### Step 3 — Draft the Prompt
Use the template in section 4. Fill in every field. Zero placeholders allowed in the final output.

### Step 4 — Quality Gate Check
Run through the checklist in section 5 before handing off.

### Step 5 — Deliver
- For PaperClipAI: paste directly into the orchestrator UI or API. Confirm workspace root is mounted.
- For DeepSeek API: send as a `user` message. No system prompt is required if the role is stated inside the prompt body.
- Split prompts over 4,000 tokens into sequenced sub-prompts with explicit handoff state.

---

## 4. Canonical Prompt Template

```
<role>
You are a PaperClipAI AWS CDK implementation agent.
Think step by step before writing any code. First, outline your plan. Then implement it.
</role>

<objective>
[One paragraph. Fully self-contained. No placeholders.]
</objective>

<project_context>
- Stack name: [name]
- Runtime: Node.js 25 (.mjs) / Go 1.24 (PROVIDED_AL2023)
- Workspace root: [absolute path]
- Active env file: [path]
- CDK conventions: ${stage}-${name}${suffix} resource naming
- Key existing paths:
    - src/archref/          Node.js lambdas + CDK stacks
    - src/archref-go/       Go lambdas
    - build/                CDK synth output
</project_context>

<functional_requirements>
1. [requirement]
2. [requirement]
</functional_requirements>

<technical_constraints>
1. Do NOT import from `@planck-climate/planck-cdk` — raw AWS CDK v2 only (see [`planck-cdk-package.skill.md`](../skills/planck-cdk-package.skill.md) for migration guide).
2. All resource names: ${stage}-${name}${suffix}.
3. Every file ≤ 400 lines (blank lines and comments excluded).
4. Every file must contain inline comments.
5. Validate env vars and constructor props with Joi.
6. Least-privilege IAM: grant only the specific actions and ARNs needed.
</technical_constraints>

<do_not>
- Import from `@planck-climate/planck-cdk` (see [`planck-cdk-package.skill.md`](../skills/planck-cdk-package.skill.md) for migration guide)
- Leave any placeholder unresolved
- Add console.log in Lambda handlers (use structured logger)
- Exceed 400 lines per file
- Create files without inline comments
</do_not>

<files>
1. [path] — [purpose]
2. [path] — [purpose]
</files>

<implementation_plan>
1. [step]
2. [step]
</implementation_plan>

<testing_requirements>
1. Add/update tests for all new behavior.
2. Cover success and failure paths.
3. Minimum 90% branch coverage on new files.
4. Run from src/ directory inside the container.
</testing_requirements>

<validation_commands>
- Node.js QA (lint + format + tests): npm run qa:node
- Go QA (vet + lint + test + sec + vuln): npm run qa:go
- Node.js tests only: npm run test:coverage
- Dependency audit: npm audit
All commands run from the src/ directory.
</validation_commands>

<acceptance_criteria>
1. [objective, measurable criterion]
2. [objective, measurable criterion]
</acceptance_criteria>

<final_report_format>
When done, respond with:
1. Files created or modified — path + one-line summary.
2. Commands run and their exit codes.
3. Any assumption made that was not stated in this prompt.
4. Risks or follow-up tasks.
</final_report_format>
```

---

## 5. Quality Gate Checklist

Before handing off any prompt, verify every item:

- [ ] Zero unresolved placeholders (`<name>`, `<path>`, `[requirement]`, etc.)
- [ ] Exact file paths specified for every deliverable
- [ ] Resource naming convention stated (`${stage}-${name}${suffix}`)
- [ ] Required env vars listed by name
- [ ] IAM requirements stated (actions + resource ARNs)
- [ ] Test expectations included (success + failure paths, ≥ 90% branch coverage)
- [ ] Inline comment requirement stated
- [ ] File length cap stated (400 lines)
- [ ] Validation commands included (correct npm script names from `package.json` and `src/package.json`)
- [ ] Acceptance criteria are objective and measurable
- [ ] `Do NOT` block covers known drift patterns for this project
- [ ] Final report format requested
- [ ] Prompt is under 4,000 tokens (split if not)

---

## 6. Token Economy

Every token spent on scaffolding is a token not spent on logic. Keep prompts lean.

### 6.1 Rules
1. **No preamble.** Start with `<role>` or the first instruction. Never open with "As a Senior Prompt Engineer, I will now..."
2. **No recap.** Never restate what was just said. Each sentence adds new information or it is deleted.
3. **Reference, don't copy.** Point to an existing file (`agents/skills/devops-reference-implementation-notes.skill.md`) instead of pasting its content.
4. **Lists over prose.** A 5-item list is always shorter and clearer than 5 sentences.
5. **One definition per constraint.** State a hard gate once (in `<technical_constraints>`) and reference it inline with a short label (`→ see constraint 1`) rather than repeating the full text.
6. **No courtesy filler.** Remove "Please", "Make sure to", "Don't forget to", "It is important that". Use direct imperatives.
7. **Abbreviate repeated terms.** Define once: `Node.js Lambda (NL)`, `CDK construct (CC)`, then use the abbreviation for the rest of the prompt.
8. **Cut the template boilerplate** that the orchestrator already knows (e.g., "AWS CDK is a framework for..."). Only include project-specific context.

### 6.2 Token Budget Targets

| Prompt type | Target token range |
|---|---|
| Single Lambda + tests | 800 – 1,200 tokens |
| CDK stack + 2 Lambdas + tests | 1,500 – 2,500 tokens |
| Full feature (stack + Lambdas + API GW + tests) | 3,000 – 4,000 tokens |
| Over 4,000 tokens | **Split into sequenced sub-prompts** |

### 6.3 Splitting Oversized Prompts
When a prompt exceeds 4,000 tokens, split it into sequenced parts with explicit state handoff:

```
Sub-prompt 1 of 3 — CDK Stack
Deliver: [files]. When done, confirm file paths and exports created.

Sub-prompt 2 of 3 — Lambda Implementation
Assumes sub-prompt 1 is complete. The following files now exist: [list].
Deliver: [files].

Sub-prompt 3 of 3 — Tests
Assumes sub-prompts 1 and 2 are complete.
Deliver: [test files].
```

---

## 7. Open Questions Protocol

If context is incomplete, produce a blocking question list **instead of** a draft prompt:

```
MISSING CONTEXT — cannot produce prompt yet.

1. [Question] — needed to determine [which files / which IAM policy / which env var].
2. [Question] — needed to determine [runtime / table name / API path].

Provide answers and I will generate the final prompt.
```

Never generate a prompt with unresolved assumptions silently embedded as comments or TODOs.
