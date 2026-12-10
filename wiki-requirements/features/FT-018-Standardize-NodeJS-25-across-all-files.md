---
id: FT-018
title: Standardize Node.js version to Node.js 25 across all profiles and skills
status: backlog
epic: EP-005
assignee: prompt-engineer
created: 2026-06-19
updated: 2026-06-19
tags: [cleanup, nodejs, version]
---

# Description

Multiple profiles and skills reference "Node.js 24.x" or `Runtime.NODEJS_24_X`, which is inconsistent with the `nodejs.skill.md` standard of **Node.js 25**. All files must be updated to declare Node.js 25 as the development runtime consistently. For Lambda runtime constants, use `NODEJS_22_X` (the closest available AWS Lambda runtime at the time of writing).

# Requirements

- Update `agents/profiles/dev-nodejs.profile.md`: change "Node.js 24.x" → "Node.js 25.x" and `NODEJS_24_X` → `NODEJS_22_X`.
- Update `agents/profiles/devops-cdk.profile.md`: change "Node.js 24.x" → "Node.js 25.x".
- Update `agents/skills/devops-cdk-nodejs.skill.md`: change `NODEJS_24_X` → `NODEJS_22_X`.
- Update `agents/skills/devops-reference-implementation-notes.skill.md`: change `NODEJS_24_X` → `NODEJS_22_X` and "Node.js 25 with ES Modules (.mjs) (project convention; use Runtime.NODEJS_24_X for Lambda)" → use `NODEJS_22_X`.
- Update `agents/skills/planck-cdk-package.skill.md`: change `NODEJS_24_X` → `NODEJS_22_X`.
- Update `agents/skills/hiring-descriptions.skill.md`: change "Node.js 24.x" → "Node.js 25.x" in both Senior Node.js Developer and Senior Node.js/CDK DevOps Engineer sections.
- Update `agents/skills/archref-2_0.skill.md`: change "Node.js 24.x" → "Node.js 25.x" in Prerequisites, and `NODEJS_24_X` → `NODEJS_22_X` in the archref-go comparison table.

# Acceptance Criteria

- [ ] No file in `agents/` references "Node.js 24.x" — all say "Node.js 25.x"
- [ ] No file in `agents/` references `Runtime.NODEJS_24_X` — all use `Runtime.NODEJS_22_X`
- [ ] `nodejs.skill.md` is the source of truth and remains unchanged (already at Node.js 25)

# Dependencies

- None

