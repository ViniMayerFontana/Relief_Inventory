# Write Epics Skill

Reusable skill for any agent that must create or update epic files (`EP-NNN`) in this wiki.

---

## 0. Requirements Directory Rule

This wiki's own epics and features live under `wiki-requirements/`.
For downstream ArchRef 2.0 projects, use `requirements/`.

Detection: if the workspace root directory name is `wiki-ai`, set `{requirements_dir}` = `wiki-requirements`; otherwise set `{requirements_dir}` = `requirements`.

---

## 1. When to Create an Epic

Create an epic when:
- A body of work spans **3 or more related features** that share a common business goal.
- The work will take multiple iterations or multiple agent profiles to complete.
- You need a single status tracker that rolls up multiple features.

Do **not** create an epic for:
- A single feature, no matter how complex — use a feature file instead.
- A loose collection of unrelated tasks — find the real grouping or skip the epic.

---

## 2. Pre-Creation Checklist

Before creating the file, answer:

1. Does this epic already exist? → Scan `index.md` Epics section and `{requirements_dir}/epics/`.
2. What features belong to it? → List existing FT-NNN IDs or note they will be created.
3. What is the next EP-NNN ID? → Find the highest existing ID in `{requirements_dir}/epics/` and increment by 1.

> **Authorization:** Only the `cto` profile is authorized to create or modify EP-NNN epic files.

---

## 3. Creation Steps

1. Create `{requirements_dir}/epics/EP-NNN-<kebab-title>.md` with the following structure, then fill every field:

```markdown
---
id: EP-NNN
title: <string>
status: backlog
features: []
created: YYYY-MM-DD
updated: YYYY-MM-DD
---

# Description

One paragraph explaining the business goal this epic addresses and why it matters.

# Goals

- [ ] Goal 1 — measurable outcome
- [ ] Goal 2 — measurable outcome

# Features

| Feature ID | Title | Status | Assignee |
|---|---|---|---|
| [FT-NNN](../features/FT-NNN-<name>.md) | Feature title | backlog | <profile> |

# Acceptance Criteria

- [ ] All child features have `status: done`
- [ ] No open blocking bugs

# Dependencies

- Dependency 1

# Out of Scope

- Not in scope: X

# Notes
```

2. Fill **all** frontmatter fields — no field may be blank:

   | Field | Rule |
   |---|---|
   | `id` | Must match filename prefix exactly (`EP-NNN`) |
   | `title` | Short noun phrase describing the business capability ("Authentication System", "User Management") |
   | `status` | Start as `backlog` |
   | `features` | List known FT-NNN IDs; update as features are added |
   | `created` | Today's date `YYYY-MM-DD` |
   | `updated` | Same as `created` on first write |

3. Write the **Description** — one paragraph answering: what business problem does this epic solve?
4. Write **Goals** — 3–5 measurable outcomes, not tasks.
5. Fill in the **Features table** with all known child features. Leave blank if none exist yet.
6. Write **Acceptance Criteria** — the epic is `done` only when all criteria pass.
7. Write **Out of Scope** — explicitly list what is excluded to prevent scope creep.
8. Add a row to `index.md` Epics section immediately.
9. For each existing feature in `features`, update its `epic` frontmatter field to point to this epic.

---

## 4. Epic vs. Feature Decision

| Situation | Use |
|---|---|
| One team, one sprint, one deliverable | Feature |
| Multiple profiles, multiple features, shared business goal | Epic |
| "This is too big for one feature" | Split into features, create an epic to group them |
| "This is just a big feature" | Keep it as one feature with many requirements |

---

## 5. Managing Child Features

When a new feature is added that belongs to this epic:
1. Add the FT-NNN to the epic's `features` frontmatter array.
2. Add a row to the epic's **Features table** with current status.
3. Update the epic's `updated` date.

When a child feature changes status:
1. Update the **Features table** row in the epic file.
2. If all features are `done`, set `status: done` on the epic and update `index.md`.

---

## 6. Status Lifecycle

```
backlog → in-progress → done
```

- Set `status: in-progress` when the first child feature moves to `in-progress`.
- Set `status: done` only after all Acceptance Criteria are met and all child features are `done`.
- Always update `updated` date on any change.
- Always update `index.md` Epics section to reflect the current status.
