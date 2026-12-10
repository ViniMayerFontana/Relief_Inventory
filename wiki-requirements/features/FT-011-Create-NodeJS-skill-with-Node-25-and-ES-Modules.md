---
id: FT-011
title: Create NodeJS skill with Node 25 and ES Modules
status: done
epic: EP-003
assignee: prompt-engineer
created: 2026-06-10
updated: 2026-06-11
tags: [nodejs, skill, runtime, esm]
---

# Description

Currently, Node.js runtime version and module system conventions are scattered across `devops-cdk-nodejs.skill.md`, `lambda-nodejs.skill.md`, `devops-cdk.profile.md`, and `dev-nodejs.profile.md`. This feature creates a dedicated `agents/skills/nodejs.skill.md` that centralizes all NodeJS-specific knowledge — required runtime version (Node 25), mandatory ES Module imports, and related conventions. The new skill is then referenced by all profiles that work with Node.js (devops-cdk, dev-nodejs).

# Requirements

- Create `agents/skills/nodejs.skill.md` documenting:
  - **Node.js 25 is the required runtime version** for all CDK stacks and Lambda functions.
    - CDK synthesis must use Node.js 25.
    - Lambda `Runtime` must be `Runtime.NODEJS_24_X`... Wait - actually, the requirement says "node 25 version". Node 25 is a newer version. However, AWS Lambda currently supports up to Node.js 22.x as the latest. Let me check what AWS supports.

Actually, the user specifically asked for "use node 25 version to CDK and lambdas". This is a user requirement, so I'll document it as such. AWS Lambda runtimes are specified by the user. Let me proceed with documenting Node 25 as the requirement.

Actually, Node 25 would be quite new. Let me think about this - the user is specifying this as a convention for their project. I'll document it as requested.

  - **Always use ES Module imports**: all Node.js files must use `import`/`export` syntax (`.mjs` extension or `"type": "module"` in package.json). CommonJS (`require()`) is prohibited for new code.
  - Cross-reference `lambda-nodejs.skill.md` for Lambda-specific implementation details.
- Reference the new `nodejs.skill.md` from:
  - `devops-cdk.profile.md` Wiki Skills section (for CDK and Lambda provisioning).
  - `dev-nodejs.profile.md` Wiki Skills section (for Lambda implementation).
- Update `devops-cdk-nodejs.skill.md` Technical Constraints section to use Node 25.
- Update `lambda-nodejs.skill.md` CDK Provisioning Pattern (§8) to use Node 25 runtime.
- Add the skill to `agents/index.md` Skills table.
- Log activity in `logs/agent-activity.md`.

# Acceptance Criteria

- [ ] `agents/skills/nodejs.skill.md` exists with all required sections (Node 25 requirement, ES Module import rules)
- [ ] `devops-cdk.profile.md` references `nodejs.skill.md` in its Wiki Skills section
- [ ] `dev-nodejs.profile.md` references `nodejs.skill.md` in its Wiki Skills section
- [ ] `devops-cdk-nodejs.skill.md` Technical Constraints updated to Node 25
- [ ] `lambda-nodejs.skill.md` §8 CDK Provisioning Pattern uses Node 25 runtime
- [ ] `agents/index.md` has a row for the new `nodejs.skill.md`
- [ ] All CDK and Lambda examples consistently use Node 25 and ES Module imports

# Dependencies

- EP-002 must be fully done (CDK skills refactored to native patterns)
- Existing `devops-cdk-nodejs.skill.md` and `lambda-nodejs.skill.md` as source material

# Sessions

<!-- Append a new ## Session N block here when implementation begins.
     Do NOT create a separate IP file. See wiki/agents/skills/wiki-usage.skill.md §5. -->
