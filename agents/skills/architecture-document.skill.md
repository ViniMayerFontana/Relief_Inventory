# Architecture Document Skill

Reusable skill for any agent that must produce an **Architecture Document** before implementation begins.

An Architecture Document is the mandatory deliverable that converts a business requirement into an unambiguous engineering contract. PaperClipAI uses it to orchestrate all downstream profiles (DevOps CDK, Dev Go, Dev NodeJS, Dev VueJS, Tester) without mid-task ambiguity.

---

## 1. When to Produce

Produce an Architecture Document for **every feature**, regardless of size, before:
- Writing CDK infrastructure code.
- Writing any Lambda handler.
- Writing any UI component.
- Creating an Implementation Plan for a developer profile.

Only skip when the user explicitly confirms the feature is pure documentation or a wiki-only change.

---

## 2. Document Template

Use this exact structure. Do not omit sections; write "N/A" with a reason if a section truly does not apply.

```markdown
## Architecture Document — [Feature Name] ([FT-NNN])

### 1. Objective
One paragraph: business problem being solved, value delivered, and user impact.
No implementation details here — only why this exists.

### 2. Service Contracts
For every Lambda endpoint exposed:

| # | Method | Path | Auth | Description |
|---|---|---|---|---|
| 1 | POST | /resource | Cognito JWT | Creates a new resource |

For each endpoint, define:
- **Request body** (field name, type, required/optional, validation rule)
- **Response body** (success shape with field names and types)
- **Error responses** (HTTP status codes and error payload shape)
- **Idempotency** — what happens on duplicate calls?

### 3. Data Model
For every DynamoDB table touched by this feature:

- **Table name:** `${stage}-<name>-table`
- **Partition key (PK):** `<field>` (`<type>`)
- **Sort key (SK):** `<field>` (`<type>`) — or "none"
- **GSIs:** List index name, PK, SK, and projection type
- **Item shape:** JSON example with all fields and their types
- **Access patterns:** List queries this table must support

### 4. AWS Services Required

| Service | Resource name | Purpose |
|---|---|---|
| Lambda | `${stage}-<name>` | Handles ... |
| DynamoDB | `${stage}-<name>-table` | Stores ... |
| API Gateway | `${stage}-<stack>restApi` | Routes ... |

### 5. Environment Variables

| Name | Type | Used by | Joi rule |
|---|---|---|---|
| `EXAMPLE_TABLE` | string | Lambda handler | `Joi.string().required()` |

### 6. IAM Grants

| Lambda | Permission | Resource |
|---|---|---|
| `${stage}-<name>` | `dynamodb:PutItem`, `dynamodb:GetItem` | `${stage}-<name>-table` |

No wildcard `*` on actions or resources unless technically unavoidable. Document the reason inline.

### 7. Delivery Order

Ordered list of who builds what:

1. **DevOps CDK** — Provisions all AWS resources. Delivers blank Lambda stubs.
2. **Dev Go / Dev NodeJS** — Implements Lambda business logic.
3. **Dev VueJS** — Implements UI layer (if applicable).
4. **Tester** — End-to-end validation against real MiniStack.

Each entry must list the specific files to create or modify.

### 8. README Responsibility

After delivery, the CTO updates `README.md` with:
- What the feature does (one paragraph).
- How to deploy locally (`npx cdk deploy --all --require-approval never` sequence).
- How to run feature tests (`npm run test:...`).
- New environment variables added.
- Any new MiniStack endpoints.
```

---

## 3. Algorithm Steps

Execute in this order:

1. **Run Pre-Document Checklist** (§4) — resolve every blocker before writing anything.
2. **Write §1 (Objective)** — one paragraph: business problem, value delivered, user impact. No implementation details.
3. **Write §2 (Service Contracts)** — for each Lambda endpoint define method, path, auth, request/response shapes, error codes, and idempotency.
4. **Write §3 (Data Model)** — for each DynamoDB table define keys, GSIs, item shape, and all access patterns.
5. **Write §4 (AWS Services Required)** — list every Lambda, Table, Bucket, API Gateway, Cognito Pool.
6. **Write §5 (Environment Variables)** — list every env var with its Joi validation rule and consumer.
7. **Write §6 (IAM Grants)** — list every Lambda-to-resource permission. No wildcards without documented justification.
8. **Write §7 (Delivery Order)** — ordered list: profile, deliverable, specific filenames.
9. **Write §8 (README Responsibility)** — state what `README.md` must be updated with after delivery.
10. **Run Post-Document Checklist** (§5) — every item must pass; no `<TODO>` or `[fill in]` may remain.
11. **Present and deliver** (§6) — embed in or link from the feature file `FT-NNN`, then log to `logs/agent-activity.md`.

---

## 4. Pre-Document Checklist

Before writing the document, confirm:

- [ ] Feature file `FT-NNN` exists in `{requirements_dir}/features/` and has `status: in-progress` (see [`wiki-usage.skill.md §1.1`](../skills/wiki-usage.skill.md) for `{requirements_dir}` resolution).
- [ ] All ambiguities resolved — if any input is unclear, ask blocking questions before writing (do not guess).
- [ ] Existing tables, Lambda names, and API routes in `README.md` have been reviewed to avoid naming collisions.
- [ ] Frontmatter schemas checked (see `agents/skills/wiki-usage.skill.md` §6).

---

## 5. Post-Document Checklist

After writing the document, verify:

- [ ] Every Lambda has a corresponding entry in §4 (AWS Services), §5 (Env Vars), and §6 (IAM Grants).
- [ ] Every DynamoDB table has all access patterns listed in §3.
- [ ] §7 Delivery Order lists specific filenames, not just profile names.
- [ ] No placeholder text remains (no `<TODO>` or `[fill in]` markers).
- [ ] Document is embedded in or linked from the feature file `FT-NNN`.

---

## 6. Presenting the Document

1. Write the full Architecture Document.
2. Present it to the user under a clear heading.
3. PaperClipAI orchestrates execution after the document is presented — only pause if the user explicitly asks to review first.
4. Log the action to `logs/agent-activity.md`.
