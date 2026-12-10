# Write Features Skill

Reusable skill for any agent that must create or update feature files (`FT-NNN`) in this wiki.

---

## 0. Requirements Directory Rule

This wiki's own epics and features live under `wiki-requirements/`.
For downstream ArchRef 2.0 projects, use `requirements/`.

Detection: if the workspace root directory name is `wiki-ai`, set `{requirements_dir}` = `wiki-requirements`; otherwise set `{requirements_dir}` = `requirements`.

---

## 1. When to Create a Feature

Create a new feature file when:
- A new deliverable unit of work is identified (business requirement, user story, bug fix with scope).
- A task is too large for a single implementation plan step and needs its own lifecycle tracking.

Do **not** create a feature for:
- A sub-task of an existing feature — add it as a requirement inside that feature's file.
- A pure infrastructure change with no business value — that belongs in a DevOps task or existing feature.

---

## 2. Pre-Creation Checklist

Before creating the file, answer:

1. Does this feature already exist? → Scan `index.md` Features table first.
2. Does it belong to an existing epic? → Read `{requirements_dir}/epics/` and set the `epic` field.
3. Who is the lead assignee? → Check `agents/index.md` for the right profile.
4. What is the next FT-NNN ID? → Find the highest existing ID in `{requirements_dir}/features/` and increment by 1.

> **Authorization:** Only the `cto` profile is authorized to create or modify FT-NNN feature files.

---

## 3. Creation Steps

1. Create `{requirements_dir}/features/FT-NNN-<kebab-title>.md` with the following structure, then fill every field:

```markdown
---
id: FT-NNN
title: <short imperative noun phrase>
status: backlog
epic: EP-NNN
assignee: <profile>
created: YYYY-MM-DD
updated: YYYY-MM-DD
tags: [<keyword>, ...]
---

# Description

One paragraph describing the business goal. Not the technical approach — the *why*.

# Requirements

- Imperative sentence, testable and specific.
- Imperative sentence, testable and specific.

# Acceptance Criteria

- [ ] Binary, testable criterion (pass/fail — no "mostly done").
- [ ] Binary, testable criterion.

# Dependencies

- Other feature IDs, env vars, external services, or AWS resources required.

# Sessions

<!-- Append a new ## Session N block here when implementation begins. -->
```

2. Fill **all** frontmatter fields — no field may be blank:

   | Field | Rule |
   |---|---|
   | `id` | Must match filename prefix exactly (`FT-NNN`) |
   | `title` | Short, imperative noun phrase ("User CRUD", "Auth Token Refresh") |
   | `status` | Start as `backlog` unless work is already underway |
   | `epic` | Set to parent epic ID if applicable; omit field entirely if none |
   | `assignee` | Profile name from `agents/index.md` (e.g., `dev-nodejs`) |
   | `created` | Today's date `YYYY-MM-DD` |
   | `updated` | Same as `created` on first write |
   | `tags` | 1–5 lowercase keywords |

3. Write the **Description** — one paragraph, business goal, not technical approach.
4. Write **Requirements** — imperative sentences, each one testable.
5. Write **Acceptance Criteria** — checkboxes; each criterion is objective and binary (pass/fail).
6. List **Dependencies** — other features, env vars, external services, AWS resources.
7. Add a row to `index.md` Features table immediately.
8. If the feature belongs to an epic, add its ID to the `features` list in `{requirements_dir}/epics/EP-NNN-<name>.md`.

---

## 4. Writing Good Requirements

| ❌ Avoid | ✅ Use instead |
|---|---|
| "Handle errors properly" | "Return HTTP 422 with `{ code, message }` for all validation failures" |
| "Store the user" | "Write user record to DynamoDB `USER_TABLE` with PK=`userId`" |
| "Make it fast" | "P99 response time < 300 ms under 100 RPS sustained load" |
| "Update the UI" | "Display a toast notification on success and redirect to `/dashboard`" |

---

## 5. Writing Good Acceptance Criteria

Each criterion must be:
- **Binary** — it either passes or fails; no "mostly done".
- **Testable** — a human or automated test can verify it without ambiguity.
- **Scoped** — covers only this feature, not adjacent behavior.

Example:
```
- [ ] POST /users returns 201 with the created user object (id, email, createdAt)
- [ ] POST /users with duplicate email returns 409
- [ ] All new Lambda handlers covered at ≥ 90% branch coverage
- [ ] CDK synth completes without errors
```

---

## 6. Status Lifecycle

```
backlog → in-progress → done
                      ↘ cancelled
```

- Set `status: in-progress` when the first session is appended to this feature.
- Set `status: done` only after all session steps are `DONE` and all Acceptance Criteria are checked.
- Set `status: cancelled` with a note in the Description if work is abandoned.
- Always update `updated` date when changing status.
- Always update `index.md` Status column to match.

## 7. Session Workflow

When implementation begins, append a `# Sessions` block to the feature file.  
See `agents/skills/wiki-usage.skill.md` section 5 for the full session format and step-tracking protocol.  
Do **not** create a separate IP file.
