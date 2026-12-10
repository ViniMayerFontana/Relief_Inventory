---
id: FT-010
title: Create CDK skill with project naming conventions
status: done
epic: EP-003
assignee: prompt-engineer
created: 2026-06-10
updated: 2026-06-11
tags: [cdk, skill, naming, convention]
---

# Description

Currently, CDK resource naming conventions and project structure rules are scattered across `devops-cdk-nodejs.skill.md` and `devops-cdk.profile.md`. This feature creates a dedicated `agents/skills/cdk.skill.md` that centralizes all CDK-specific knowledge — project name requirements, AWS component naming, stack structure — and updates the naming convention from `${stage}-${name}${suffix}` to `${stage}-${stackName}-${componentName}-${suffix}` to support multi-stack projects. The new skill is then referenced by `devops-cdk.profile.md` and `devops-cdk-nodejs.skill.md`.

# Requirements

- Create `agents/skills/cdk.skill.md` documenting:
  - **Project name is mandatory**: it must be defined and used to create AWS component names.
  - **Project name in package.json**: the project name must be declared in `src/package.json` (the `name` field).
  - **Stack naming**: the project name is the default name of the first CDK stack. Additional stacks can be added to the project.
  - **AWS resource naming convention**: all AWS resources must follow the pattern `${stage}-${stackName}-${componentName}-${suffix}` (three-part scope).
    - `stage` — deployment stage (e.g., `dev`, `stg`, `prd`)
    - `stackName` — the CDK stack name (e.g., `archref`, `auth`)
    - `componentName` — the resource's functional name (e.g., `image`, `user`, `api`)
    - `suffix` — abbreviated resource type (e.g., `bucket`, `table`, `fn`, `api`, `pool`)
  - Examples: `dev-archref-image-bucket`, `stg-auth-user-table`, `prd-archref-api`
- Update `devops-cdk-nodejs.skill.md` §4 (Resource Naming Convention) to adopt `${stage}-${stackName}-${componentName}-${suffix}`.
- Reference the new `cdk.skill.md` from `devops-cdk.profile.md` Wiki Skills section.
- Update `cto.profile.md` acceptance criteria to check for the new three-part naming pattern.
- Add the skill to `agents/index.md` Skills table.
- Log activity in `logs/agent-activity.md`.

# Acceptance Criteria

- [ ] `agents/skills/cdk.skill.md` exists with all required sections (project name, package.json, stack naming, three-part resource naming convention)
- [ ] `devops-cdk-nodejs.skill.md` §4 updated to `${stage}-${stackName}-${componentName}-${suffix}`
- [ ] `devops-cdk.profile.md` references `cdk.skill.md` in its Wiki Skills section
- [ ] `cto.profile.md` acceptance criteria includes three-part naming pattern check
- [ ] `agents/index.md` has a row for the new `cdk.skill.md`
- [ ] All examples and patterns use the new three-part naming convention

# Dependencies

- EP-002 must be fully done (CDK skills refactored to native patterns)
- Existing `devops-cdk-nodejs.skill.md` as the source for current naming conventions

# Sessions

<!-- Append a new ## Session N block here when implementation begins.
     Do NOT create a separate IP file. See wiki/agents/skills/wiki-usage.skill.md §5. -->
