---
id: FT-008
title: Update CDK skills to use native package code
status: done
epic: EP-002
assignee: prompt-engineer
created: 2026-06-09
updated: 2026-06-09
tags: [cdk, skill, refactoring, native]
---

# Description

All CDK-related skills that currently reference `@planck-climate/planck-cdk` must be updated to use only native `aws-cdk-lib` constructs. Inline examples and constraints referencing the package must be replaced with the equivalent raw CDK v2 patterns. References to the deprecated package should point to the new `planck-cdk-package.skill.md` as a cross-reference for legacy code understanding, but all active patterns, templates, and examples must use native CDK exclusively.

# Requirements

- Update the following skills to remove inline `@planck-climate/planck-cdk` references:

  | Skill | Changes Required |
  |---|---|
  | `devops-cdk-nodejs.skill.md` | §3 "Never Import" — keep prohibition but add cross-ref to planck-cdk-package; §11 checklist — update reference |
  | `devops-reference-implementation-notes.skill.md` | Replace §2.3, §3.4, §5 Do NOT use references with cross-ref to planck-cdk-package; keep native CDK examples |
  | `lambda-nodejs.skill.md` | §8 CDK Provisioning Pattern — replace planck-cdk `Lambda` wrapper example with raw CDK `Function` |
  | `lambda-go.skill.md` | §8 CDK Provisioning Pattern — replace planck-cdk `Lambda` wrapper example with raw CDK `Function` |
  | `archref-2_0.skill.md` | Line 44 — update prohibition text to cross-ref planck-cdk-package; Line 975 — change from "Core Dependencies" to "Legacy Dependencies" with cross-ref |
  | `dev-bestpractices.skill.md` | CDK-specific section — replace planck-cdk reference with cross-ref |
  | `hiring-descriptions.skill.md` | Role description — replace planck-cdk prohibition with native CDK requirement; reference planck-cdk-package for awareness |
  | `prompt-engineering.skill.md` | Template §4 and §5 — replace inline planck-cdk Do NOT rules with cross-ref to planck-cdk-package |

- Update `devops-cdk.profile.md` to:
  - Remove §"Core Responsibilities" item 1 ("Always Use @planck-climate/planck-cdk Wrappers") — replace with native CDK construct pattern
  - Update §"Wiki Skills" reference description to reference planck-cdk-package skill
  - Update §"Acceptance Criteria" — keep the existing prohibition, align it with native CDK requirement
  - Add planck-cdk-package skill to the Wiki Skills list

- Update `cto.profile.md` to:
  - Add planck-cdk-package skill to Domain Understanding or Behavior Rules cross-references
  - Keep existing prohibition but ensure it references the new skill

- Log activity in `logs/agent-activity.md`

# Acceptance Criteria

- [ ] `lambda-nodejs.skill.md` §8 shows raw CDK `Function`, `Code`, `Runtime` — no planck-cdk imports
- [ ] `lambda-go.skill.md` §8 shows raw CDK `Function` with `PROVIDED_AL2023` — no planck-cdk imports
- [ ] `devops-cdk-nodejs.skill.md` §3 prohibition references `planck-cdk-package.skill.md` as cross-reference
- [ ] `devops-reference-implementation-notes.skill.md` has no inline planck-cdk examples — all use `aws-cdk-lib`
- [ ] `devops-cdk.profile.md` no longer mandates planck-cdk wrappers — all patterns use native CDK
- [ ] `cto.profile.md` references the new planck-cdk-package skill in its cross-references
- [ ] `prompt-engineering.skill.md` canonical template replaces inline planck-cdk Do NOT with cross-ref
- [ ] All `@planck-climate/planck-cdk` import examples are removed from CDK skills (kept only in planck-cdk-package skill)

# Dependencies

- FT-007 must be completed first (planck-cdk-package skill must exist to cross-reference)

# Sessions

<!-- Append a new ## Session N block here when implementation begins.
     Do NOT create a separate IP file. See wiki/agents/skills/wiki-usage.skill.md §5. -->
