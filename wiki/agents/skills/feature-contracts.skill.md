# Feature Contracts Skill

Reusable skill for the Tech Lead (and any agent acting as one) to **embed implementation-grade contracts into a feature file** so that every downstream profile can work autonomously with zero ambiguity.

A feature file written at the *business requirements* level is insufficient for AI agents. This skill upgrades it to *engineering contract* level.

---

## 1. When to Apply This Skill

Apply after the Architecture Document (see `architecture-document.skill.md`) is complete and before creating Implementation Plans for any downstream profile.

Do **not** write feature contracts before the Architecture Document — the doc is the source of truth; the feature file reflects it.

---

## 2. Algorithm Steps

Execute in this order for every feature file being upgraded:

1. **Confirm prerequisites** — verify the Architecture Document exists and is complete for this feature (§1 rule).
2. **Review §3 (Profile Capability Map)** — identify which profiles will consume this feature and what each needs.
3. **Upgrade Requirements** (§4) — rewrite each requirement at contract level using the `[LAYER] [ACTION]: [SPEC]` format with Input/Output/Error sub-fields.
4. **Upgrade Acceptance Criteria** (§5) — rewrite each criterion as binary, testable, referencing specific API/DB contracts.
5. **Add Architecture section** (§6) — embed the Architecture Document reference with key contracts summarised inline.
6. **Add Delivery Order section** (§7) — table listing profile, deliverable, and specific filenames in execution sequence.
7. **Run Feature File Upgrade Checklist** (§8) — every checkbox must pass before the feature is handed off.
8. **Update frontmatter** — set `updated` to today's date.

---

## 3. Profile Capability Map

To write contracts correctly, you must know what each profile needs:

| Profile | Needs from the feature file |
|---|---|
| **DevOps CDK** | Table names, Lambda names, API routes, env var names, IAM grant requirements, resource naming pattern |
| **Dev NodeJS** | Endpoint method/path/auth, request/response schema, error codes, env var names, DynamoDB access patterns, expected file structure |
| **Dev Go** | Same as Dev NodeJS, plus Go module path if relevant |
| **Dev VueJS** | API endpoint URLs, request/response shapes, UI states (loading, error, success), route paths |
| **Tester** | All acceptance criteria, expected HTTP codes, edge cases, data setup requirements |
| **Prompt Engineer** | Fully self-contained requirements — no external context needed to write a PaperClipAI prompt |

---

## 4. Upgrading Feature Requirements

### 4.1 Rule: Every Requirement Must Be a Contract

| ❌ Business-level (insufficient) | ✅ Contract-level (correct) |
|---|---|
| "Create a user" | "POST `/users` — Cognito JWT required — body: `{ email: string, role: 'admin'\|'viewer' }` — response 201: `{ id, email, role, createdAt }` — error 409 if email exists" |
| "Store the session" | "Write item to `${stage}-sessions-table` (PK: `userId`, SK: `sessionId`) with TTL of 3600 seconds" |
| "Notify the user" | "Publish to SNS topic `${stage}-notifications-topic` with message `{ userId, eventType, payload }`" |
| "Validate input" | "Joi schema: `{ email: Joi.string().email().required(), role: Joi.string().valid('admin','viewer').required() }` — on failure return 422 with `{ code: 'VALIDATION_ERROR', message }`" |

### 4.2 Requirement Writing Format

Each requirement in the feature file must follow this format when applicable:

```
- [LAYER] [ACTION]: [TECHNICAL SPEC]
  - Input: ...
  - Output: ...
  - Error: ...
```

Examples:
```
- [API] POST /users: Create a new user in Cognito and DynamoDB.
  - Input: `{ email: string (required), role: 'admin'|'viewer' (required) }`
  - Output 201: `{ id: string, email: string, role: string, createdAt: ISO8601 }`
  - Error 409: `{ code: 'USER_EXISTS', message: '...' }` — when email already registered

- [DB] Write to `${stage}-userstable` (PK: userId, SK: 'PROFILE'):
  - Fields: `{ userId, email, role, createdAt, updatedAt }`
  - On create: generate userId with `crypto.randomUUID()`

- [IAM] Lambda `${stage}-create-user` must have:
  - `cognito-idp:AdminCreateUser` on `${stage}-users-pool`
  - `dynamodb:PutItem` on `${stage}-userstable`
```

---

## 5. Upgrading Acceptance Criteria

Each acceptance criterion must be binary (pass/fail), testable, and reference specific contracts:

| ❌ Vague | ✅ Testable contract |
|---|---|
| "User is created successfully" | "POST /users returns 201 with `{ id, email, role, createdAt }`; item exists in DynamoDB" |
| "Errors are handled" | "POST /users with duplicate email returns 409 `{ code: 'USER_EXISTS' }`" |
| "Auth works" | "POST /users without Authorization header returns 401" |
| "Tests pass" | "All Lambda handlers for this feature have ≥ 90% branch coverage; `npm run test:node` exits 0" |

---

## 6. Adding an Architecture Document Reference

After the Architecture Document is produced, embed a reference in the feature file under a new **Architecture** section:

```markdown
# Architecture

> See full Architecture Document in the feature file's `# Sessions` section §Objective,
> or inline below.

- **API endpoints:** POST /users (Cognito JWT)
- **Tables:** `${stage}-userstable` (PK: userId)
- **Lambdas:** `${stage}-create-user`
- **Env vars:** `USERS_TABLE`, `COGNITO_USER_POOL_ID`
- **Delivery order:** DevOps CDK → Dev NodeJS → Tester
```

---

## 7. Delivery Order in the Feature File

Add a **Delivery Order** section listing which profiles execute in which sequence, and what each delivers:

```markdown
# Delivery Order

| Step | Profile | Deliverable |
|---|---|---|
| 1 | devops-cdk | DynamoDB table, Lambda stub, API Gateway route |
| 2 | dev-nodejs | Lambda handler with Joi validation |
| 3 | tester | Integration tests for POST /users (201, 409, 401, 422) |
```

---

## 8. Feature File Upgrade Checklist

After applying this skill, verify the feature file contains:

- [ ] Every requirement written at contract level (method, path, schema, error codes)
- [ ] Every DynamoDB table named with `${stage}-<name>-table` pattern
- [ ] Every Lambda named with `${stage}-<name>` pattern
- [ ] Every env var named and Joi-validated
- [ ] Every IAM grant listed explicitly (no wildcards)
- [ ] All acceptance criteria are binary and reference specific API/DB contracts
- [ ] Architecture Document reference added
- [ ] Delivery Order section added
- [ ] `updated` date in frontmatter reflects today
