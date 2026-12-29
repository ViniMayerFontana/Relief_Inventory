# Wiki Index

This is the living knowledge base for **archref-2.0**.  
Read [agents/index.md](agents/index.md) for agent instructions, and
[`dsh/README.md`](../dsh/README.md) for the DeepSeek agent harness.

## Requirements

Requirements are GitHub issues: epics are parent issues labeled `epic`; features,
implementation plans, and lessons-learned are its sub-issues labeled `feature`,
`implementation-plan`, `lesson-learned` (creation mechanics:
`skills/write-requirements/SKILL.md` §0, via the `github-issues` skill from
`github/awesome-copilot`). Legacy on-disk requirement trees (epics/features folders)
were removed — never recreate them; history lives in GitHub.

### Epics
| ID | Title | Status |
|----|-------|--------|
| EP-001 | Improve Project Infrastructure | done |
| EP-002 | CDK Skills Refactoring — planck-cdk Isolation | done |
| EP-003 | Skill Extraction — CDK and NodeJS Knowledge from Profiles | done |
| EP-004 | Requirements Folder Separation — wiki-requirements for wiki-ai | backlog |
| EP-005 | ArchRef Knowledge Base Cleanup and Standard Enforcement | backlog |
| EP-006 | ClimateHarness — Climate Map and Agent Chat Site | backlog |

### Features
| ID | Title | Status |
|----|-------|--------|
| FT-001 | Enforce project/wiki structural separation | done |
| FT-002 | Create Linux environment skill | done |
| FT-003 | Embed implementation plans as sessions in features | done |
| FT-004 | CTO as project domain specialist | done |
| FT-005 | Create project reset script | done |
| FT-006 | Remove obsolete files and directories | done |
| FT-007 | Create planck-cdk-package reference skill | done |
| FT-008 | Update CDK skills to use native package code | done |
| FT-009 | Standardize component naming convention across CDK skills | done |
| FT-010 | Create CDK skill with project naming conventions | done |
| FT-011 | Create NodeJS skill with Node 25 and ES Modules | done |
| FT-012 | Migrate existing epics/features from requirements/ to wiki-requirements/ | done |
| FT-013 | Update wiki-usage.skill.md for project-aware path detection | done |
| FT-014 | Update write-features.skill.md and write-epics.skill.md for project-aware paths | done |
| FT-015 | Update remaining skills and index.md for new folder structure | done |
| FT-016 | Remove PAPERCLIP_NODE_MAX_OLD_SPACE_SIZE from archref-2_0.skill.md | backlog |
| FT-017 | Replace axios with native fetch and add axios prohibition | backlog |
| FT-018 | Standardize Node.js version to Node.js 25 across all profiles and skills | backlog |
| FT-019 | Remove env var default initialization pattern from all skills and profiles | backlog |
| FT-020 | Extract Docker Compose documentation from archref-2_0.skill.md into docker-dockerfile.skill.md | backlog |
| FT-021 | Add curl example mandate to prompt-engineer profile | backlog |
| FT-022 | Scaffold Vue 3 + Leaflet workspace shell | done |
| FT-023 | Create Node.js mock backend and authentication API | done |
| FT-024 | Create Climate Gateway HTTP client with async polling | backlog |
| FT-025 | Create map-data API sourced from the Climate Gateway | backlog |
| FT-026 | Create chat and conversation API with simulated agent | backlog |
| FT-027 | Build the Leaflet map panel | in-progress |
| FT-028 | Build conversations and chat UI with agent combobox | backlog |
| FT-029 | Create test suite, gateway mock, and fixtures | backlog |

> **Migration note (2026-11-05):** agent profiles, copilots, and the core operational
> skills were migrated to the DeepSeek harness in [`dsh/`](../dsh/README.md).
> Remaining skills under `agents/skills/` are reference material.

## Agents
- [Agent Catalog](agents/index.md) — migrated to `dsh/` (profiles + core skills)
- [Reference Skills](agents/skills/)

## Decisions (ADRs)
_Add ADRs under `kb/decisions/` as `NNN-<slug>.md`._

## Tutorials
_Add step-by-step guides under `kb/tutorials/`._
