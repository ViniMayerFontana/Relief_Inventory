---
id: EP-005
title: ArchRef Knowledge Base Cleanup and Standard Enforcement
status: backlog
features: [FT-016, FT-017, FT-018, FT-019, FT-020, FT-021]
created: 2026-06-19
updated: 2026-06-19
---

# Description

The ArchRef 2.0 knowledge base (skills, profiles, documentation) has accumulated inconsistencies, outdated patterns, and references that contradict current best practices. This epic enforces six concrete standards across the wiki: remove the `PAPERCLIP_NODE_MAX_OLD_SPACE_SIZE` env var reference, replace `axios` with native Node.js `fetch` and prohibit `axios` in all Node.js profiles/skills, standardise the Node.js runtime declaration to **Node.js 25** across all files, remove `|| 'default'` env var fallback patterns, extract Docker Compose documentation out of `archref-2_0.skill.md` into the dedicated `docker-dockerfile.skill.md` (only referenced on demand), and empower the `prompt-engineer` profile to add `curl` examples wherever documentation references URLs or APIs without them.

# Goals

- [ ] All references to `PAPERCLIP_NODE_MAX_OLD_SPACE_SIZE` removed from the wiki
- [ ] No profile or skill references `axios` — all HTTP clients use native Node.js `fetch`
- [ ] Node.js runtime is consistently declared as **Node.js 25** across all profiles, skills, and Lambda runtime references
- [ ] No env var fallback pattern (`|| 'default'`) exists in any skill or profile — env vars are read without defaults
- [ ] Docker Compose content removed from `archref-2_0.skill.md` and consolidated in `docker-dockerfile.skill.md`
- [ ] `prompt-engineer` profile includes a mandate to add `curl` examples to all documentation that references URLs or APIs

# Features

| Feature ID | Title | Status | Assignee |
|---|---|---|---|
| [FT-016](../features/FT-016-Remove-PAPERCLIP-NODE-MAX-OLD-SPACE-SIZE.md) | Remove PAPERCLIP_NODE_MAX_OLD_SPACE_SIZE from archref-2_0.skill.md | backlog | prompt-engineer |
| [FT-017](../features/FT-017-Replace-axios-with-native-fetch.md) | Replace axios with native fetch and add axios prohibition | backlog | prompt-engineer |
| [FT-018](../features/FT-018-Standardize-NodeJS-25-across-all-files.md) | Standardize Node.js version to Node.js 25 across all profiles and skills | backlog | prompt-engineer |
| [FT-019](../features/FT-019-Remove-env-var-default-initialization.md) | Remove env var default initialization pattern from all skills and profiles | backlog | prompt-engineer |
| [FT-020](../features/FT-020-Extract-Docker-Compose-from-archref-skill.md) | Extract Docker Compose documentation from archref-2_0.skill.md into docker-dockerfile.skill.md | backlog | prompt-engineer |
| [FT-021](../features/FT-021-Add-curl-examples-mandate-to-prompt-engineer.md) | Add curl example mandate to prompt-engineer profile | backlog | prompt-engineer |

# Acceptance Criteria

The epic is considered **done** when all of the following are true:

- [ ] All child features have `status: done`
- [ ] `grep -r PAPERCLIP_NODE_MAX_OLD_SPACE_SIZE agents/` returns zero matches
- [ ] `grep -ri axios agents/` returns zero matches
- [ ] Every profile and skill that mentions a Node.js runtime now says **Node.js 25** consistently
- [ ] `grep -rn '|| ' agents/skills/ministack-deploy.skill.md` shows no `|| 'default'` patterns for env vars
- [ ] `archref-2_0.skill.md` contains no Docker Compose sections — all Docker Compose content lives in `docker-dockerfile.skill.md`
- [ ] `prompt-engineer.profile.md` includes a responsibility to add `curl` examples to documentation with URLs/APIs
- [ ] `index.md` updated with the new EP-005 entry

# Dependencies

- None — all changes are confined to `agents/` directory (profiles + skills) and `wiki-requirements/`

# Out of Scope

- Changes to `src/` (Lambda handlers, CDK stacks, test files — no code changes)
- Changes to `kb/` directory structure
- Changes to downstream ArchRef 2.0 project files
- Introducing new profiles or skills beyond what is listed
- Docker Compose removal from the actual project — only documentation changes

# Notes

**Ordering:** Features should be implemented in dependency order — FT-021 (curl mandate) is the most independent, FT-020 (Docker Compose extraction) requires careful surgical editing of `archref-2_0.skill.md`. All features touch only `.md` files in `agents/`.

**Key files to modify:**
- `agents/skills/archref-2_0.skill.md` — PAPERCLIP reference, Docker Compose sections, Node.js version
- `agents/skills/ministack-deploy.skill.md` — env var fallback patterns
- `agents/skills/nodejs.skill.md` — already on Node.js 25, verify consistency
- `agents/skills/devops-cdk-nodejs.skill.md` — Lambda runtime reference
- `agents/skills/devops-reference-implementation-notes.skill.md` — Node.js version, runtime
- `agents/skills/planck-cdk-package.skill.md` — Lambda runtime reference
- `agents/skills/hiring-descriptions.skill.md` — Node.js version references
- `agents/profiles/dev-nodejs.profile.md` — Node.js version, runtime
- `agents/profiles/devops-cdk.profile.md` — Node.js version, runtime
- `agents/profiles/tester.profile.md` — axios references
- `agents/skills/docker-dockerfile.skill.md` — Docker Compose documentation target
