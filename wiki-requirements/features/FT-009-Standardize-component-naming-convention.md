---
id: FT-009
title: Standardize component naming convention across CDK skills
status: done
epic: EP-002
assignee: prompt-engineer
created: 2026-06-09
updated: 2026-06-09
tags: [cdk, skill, naming, convention]
---

# Description

The CDK skills currently use multiple naming patterns for construct component IDs: `${this.name}{Type}` (e.g., `archrefLambda`, `archrefTable`), `${stage}-${name}${suffix}` for resource names, and mixed conventions across profiles. This feature standardizes the **construct logical ID** pattern to `{stage}-{name}Component` (e.g., `dev-archrefRestApi`) as the canonical convention for CDK construct IDs across all skills, while keeping `{stage}-{name}${suffix}` for AWS resource names (e.g., `dev-archrefrestapi`).

# Requirements

- Document the dual naming convention clearly in `devops-cdk-nodejs.skill.md`:
  - **Construct logical ID (CDK `this` ID):** `{stage}-{name}Component` — e.g., `new RestApi(this, 'dev-archrefRestApi', ...)`
  - **AWS resource name (for AWS console):** `{stage}-{name}{suffix}` — e.g., `restApiName: 'dev-archrefrestapi'`
- Update all CDK construct examples in `devops-cdk-nodejs.skill.md` to use `{stage}-{name}Component` pattern for construct IDs
- Update `devops-reference-implementation-notes.skill.md` to document both naming dimensions and use the Component pattern in examples
- Update `devops-cdk.profile.md` to enforce the Component naming convention in its rules
- Ensure `cto.profile.md` acceptance criteria checks for Component naming
- Update `dev-bestpractices.skill.md` to include the Component naming rule
- Log activity in `logs/agent-activity.md`

# Acceptance Criteria

- [ ] `devops-cdk-nodejs.skill.md` §4 (Resource Naming) has a new subsection for Construct Logical ID naming: `{stage}-{name}Component`
- [ ] All construct examples use the `{stage}-{name}Component` pattern (e.g., `dev-archrefRestApi`, `dev-archrefTable`)
- [ ] AWS resource names keep the `{stage}-{name}{suffix}` pattern (e.g., `dev-archrefrestapi`, `dev-archreftable`)
- [ ] `devops-cdk.profile.md` includes Component naming in its core rules
- [ ] `dev-bestpractices.skill.md` CDK section includes Component naming
- [ ] `cto.profile.md` quality gate checks for `{stage}-{name}Component` pattern

# Dependencies

- FT-008 should be completed before or concurrently with this feature (native CDK patterns are the foundation for naming updates)

# Sessions

<!-- Append a new ## Session N block here when implementation begins.
     Do NOT create a separate IP file. See wiki/agents/skills/wiki-usage.skill.md §5. -->
