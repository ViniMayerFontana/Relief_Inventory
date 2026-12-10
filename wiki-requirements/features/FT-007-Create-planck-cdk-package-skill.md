---
id: FT-007
title: Create planck-cdk-package reference skill
status: done
epic: EP-002
assignee: prompt-engineer
created: 2026-06-09
updated: 2026-06-09
tags: [cdk, skill, refactoring, planck-cdk]
---

# Description

Create a centralized reference skill `agents/skills/planck-cdk-package.skill.md` that documents the `@planck-climate/planck-cdk` package: its wrappers (`Lambda`, `Table`, `Bucket`, `RestApi`, `Secret`), stage-prefixing behavior, naming conventions, and a migration guide showing the equivalent raw `aws-cdk-lib` constructs. This skill serves as the single source of truth for the deprecated package, allowing all other skills to remove inline references.

# Requirements

- Create `agents/skills/planck-cdk-package.skill.md` documenting:
  - Package overview: what `@planck-climate/planck-cdk` provides
  - Wrapper API surface: `Lambda`, `Table`, `Bucket`, `RestApi`, `Secret` — their signatures and behavior
  - Stage-prefixing naming convention: `${STAGE}-${name}` automatic prefixing
  - Migration guide: equivalent raw CDK v2 construct for each wrapper
  - Migration example: before/after code snippets for each wrapper type
- The skill must clearly state this package is deprecated for new code
- Reference the skill from `prompt-engineering.skill.md` as a cross-reference instead of inline planck-cdk rules
- Add the skill to `agents/index.md` Skills table
- Log activity in `logs/agent-activity.md`

# Acceptance Criteria

- [ ] `agents/skills/planck-cdk-package.skill.md` exists with all required sections
- [ ] Each wrapper (`Lambda`, `Table`, `Bucket`, `RestApi`, `Secret`) has a documented raw CDK equivalent with working code
- [ ] `agents/index.md` has a row for the new skill
- [ ] No inline `@planck-climate/planck-cdk` import examples appear in the planck-cdk-package skill (it describes the package, it does not use it)

# Dependencies

- Existing `archref-2_0.skill.md` project dependencies section (documents `@planck-climate/planck-cdk` as a core dependency)

# Sessions

<!-- Append a new ## Session N block here when implementation begins.
     Do NOT create a separate IP file. See wiki/agents/skills/wiki-usage.skill.md §5. -->
