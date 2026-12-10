---
id: EP-002
title: CDK Skills Refactoring — planck-cdk Isolation
status: done
features: [FT-007, FT-008, FT-009]
created: 2026-06-09
updated: 2026-06-09
---

# Description

The knowledge base currently scatters references to `@planck-climate/planck-cdk` across 8+ skill files and 2 profile files. This creates duplication, inconsistency (some skills prohibit it, the `devops-cdk` profile mandates it), and maintenance friction. This epic centralizes all `planck-cdk` knowledge into a single reference skill, updates all CDK skills to show raw `aws-cdk-lib` patterns exclusively, and standardizes the component naming convention to `{stage}-{name}Component`.

# Goals

- [ ] Eliminate all scattered `@planck-climate/planck-cdk` references across skills, converging them into one authoritative skill.
- [ ] All CDK skills and profiles use native `aws-cdk-lib` constructs exclusively in examples, templates, and constraints.
- [ ] Component naming convention `{stage}-{name}Component` is consistently enforced across all CDK-related skills and profiles.

# Features

| Feature ID | Title | Status | Assignee |
|---|---|---|---|
| [FT-007](../features/FT-007-Create-planck-cdk-package-skill.md) | Create planck-cdk-package reference skill | backlog | prompt-engineer |
| [FT-008](../features/FT-008-Update-CDK-skills-to-native-patterns.md) | Update CDK skills to use native package code | backlog | prompt-engineer |
| [FT-009](../features/FT-009-Standardize-component-naming-convention.md) | Standardize component naming convention across CDK skills | backlog | prompt-engineer |

# Acceptance Criteria

The epic is considered **done** when all of the following are true:

- [ ] All child features have `status: done`
- [ ] `agents/skills/planck-cdk-package.skill.md` exists and documents the full `@planck-climate/planck-cdk` API surface (wrappers, naming, migration guide)
- [ ] Every skill that previously referenced `@planck-climate/planck-cdk` now references the new skill or uses native patterns exclusively
- [ ] No remaining `@planck-climate/planck-cdk` import examples exist in CDK skills except in the dedicated reference skill
- [ ] `devops-cdk.profile.md` no longer mandates planck-cdk wrappers — uses native CDK constructs
- [ ] Component naming `{stage}-{name}Component` is documented and enforced across all CDK skills
- [ ] `index.md` updated with new skill entry and epic/feature rows

# Dependencies

- No external dependencies — fully contained in this wiki's `agents/` directory.

# Out of Scope

- Changes to `src/` source code (CDK stacks, Lambda handlers, tests)
- Changes to `kb/concepts/`, `kb/decisions/`, or `kb/tutorials/`
- Changes to profiles other than `devops-cdk` and `cto` (only to update skill references)

# Notes

The `devops-cdk.profile.md` currently has a contradiction: section "Core Responsibilities" item 1 says "Always Use @planck-climate/planck-cdk Wrappers" while the Acceptance Criteria section says "No @planck-climate/planck-cdk imports". This epic resolves that contradiction in favor of native CDK.
