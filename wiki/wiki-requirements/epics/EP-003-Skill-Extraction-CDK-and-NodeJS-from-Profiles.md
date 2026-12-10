---
id: EP-003
title: Skill Extraction — CDK and NodeJS Knowledge from Profiles
status: done
features: [FT-010, FT-011]
created: 2026-06-10
updated: 2026-06-11
---

# Description

The `devops-cdk` and `dev-nodejs` profiles currently embed project-wide conventions (CDK resource naming, Node.js runtime version, module system) directly inside profile files or mixed into combined skills (`devops-cdk-nodejs.skill.md`). This creates duplication and makes it hard to enforce consistent rules across profiles. This epic extracts CDK-specific and NodeJS-specific conventions into two dedicated skill files — `cdk.skill.md` and `nodejs.skill.md` — and relates them to all profiles that need them.

# Goals

- [ ] Centralize all CDK resource naming and project structure conventions into a single `cdk.skill.md` skill.
- [ ] Centralize all Node.js runtime and module system conventions (Node 25, ES Modules) into a single `nodejs.skill.md` skill.
- [ ] Every profile that needs CDK or NodeJS knowledge references the new skills instead of relying on scattered inline rules.
- [ ] Naming convention updated to `${stage}-${stackName}-${componentName}-${suffix}` (three-part scope) across all CDK skills.

# Features

| Feature ID | Title | Status | Assignee |
|---|---|---|---|
| [FT-010](../features/FT-010-Create-CDK-skill-with-project-naming-conventions.md) | Create CDK skill with project naming conventions | backlog | prompt-engineer |
| [FT-011](../features/FT-011-Create-NodeJS-skill-with-Node-25-and-ES-Modules.md) | Create NodeJS skill with Node 25 and ES Modules | backlog | prompt-engineer |

# Acceptance Criteria

The epic is considered **done** when all of the following are true:

- [ ] All child features have `status: done`
- [ ] `agents/skills/cdk.skill.md` exists with CDK naming conventions, project name rules, and stack structure
- [ ] `agents/skills/nodejs.skill.md` exists with Node.js 25 requirement and ES Module import rules
- [ ] `devops-cdk.profile.md` references `cdk.skill.md` and `nodejs.skill.md` in its Wiki Skills section
- [ ] `dev-nodejs.profile.md` references `nodejs.skill.md` in its Wiki Skills section
- [ ] `devops-cdk-nodejs.skill.md` naming conventions updated to `${stage}-${stackName}-${componentName}-${suffix}`
- [ ] `cto.profile.md` acceptance criteria updated for the new naming convention
- [ ] `agents/index.md` updated with new skill entries and feature/epic rows
- [ ] `index.md` updated with new epic and feature rows

# Dependencies

- EP-002 must be fully done (CDK skills refactored to native patterns)
- Existing `devops-cdk-nodejs.skill.md`, `lambda-nodejs.skill.md`, `devops-cdk.profile.md`, and `dev-nodejs.profile.md` as source material

# Out of Scope

- Changes to `src/` source code (CDK stacks, Lambda handlers, tests)
- Changes to profiles other than `devops-cdk`, `dev-nodejs`, and `cto`
- Creating or modifying Go skill files
- Changes to `kb/concepts/`, `kb/decisions/`, or `kb/tutorials/`

# Notes

The new naming convention `${stage}-${stackName}-${componentName}-${suffix}` introduces a three-part scope (stage, stack name, component name) instead of the current two-part `${stage}-${name}${suffix}` pattern. This allows multiple stacks within the same project to have uniquely named resources without collisions.
