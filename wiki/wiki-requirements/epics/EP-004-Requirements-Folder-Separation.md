---
id: EP-004
title: Requirements Folder Separation — wiki-requirements for wiki-ai
status: in-progress
features: [FT-012, FT-013, FT-014, FT-015]
created: 2026-06-19
updated: 2026-06-19
---

# Description

This wiki (`wiki-ai`) is a meta-project: its knowledge base is used both to manage its own requirements and as a template/reference for other ArchRef 2.0 projects. Currently, all epics and features live under `requirements/`, which causes ambiguity — when an agent reads a skill that says "create a feature in `requirements/features/`", it is unclear whether that refers to the wiki-ai project's own requirements or to a downstream project's requirements. This epic creates a dedicated `wiki-requirements/` folder for this project's own epics and features, while keeping `requirements/` as the standard path for downstream ArchRef 2.0 projects. All wiki skills that reference `requirements/` paths must be updated to be project-aware.

# Goals

- [x] Move all existing wiki-ai epics and features from `requirements/` to `wiki-requirements/`
- [x] All wiki skills (`wiki-usage`, `write-features`, `write-epics`, `prompt-engineering`, `architecture-document`) are project-aware — they default to `wiki-requirements/` for this project and `requirements/` for others
- [x] `index.md` links point to the new `wiki-requirements/` paths
- [x] Internal links within existing EP-NNN and FT-NNN files are valid after the move
- [x] No breaking changes to downstream projects that reference this wiki as a pattern

# Features

| Feature ID | Title | Status | Assignee |
|---|---|---|---|
| [FT-012](../features/FT-012-Migrate-requirements-to-wiki-requirements.md) | Migrate existing epics/features from requirements/ to wiki-requirements/ | done | prompt-engineer |
| [FT-013](../features/FT-013-Update-wiki-usage-skill-for-project-aware-paths.md) | Update wiki-usage.skill.md for project-aware path detection | done | prompt-engineer |
| [FT-014](../features/FT-014-Update-write-features-and-write-epics-skills.md) | Update write-features.skill.md and write-epics.skill.md for project-aware paths | done | prompt-engineer |
| [FT-015](../features/FT-015-Update-remaining-skills-and-index-for-new-folder.md) | Update remaining skills and index.md for new folder structure | done | prompt-engineer |

# Acceptance Criteria

The epic is considered **done** when all of the following are true:

- [x] All child features have `status: done`
- [x] `wiki-requirements/epics/` exists with all EP-NNN files migrated from `requirements/epics/`
- [x] `wiki-requirements/features/` exists with all FT-NNN files migrated from `requirements/features/`
- [x] All internal links (e.g., `../features/FT-NNN-*`) in EP-NNN files resolve correctly
- [x] All internal links (e.g., `../epics/EP-NNN-*`) in FT-NNN files resolve correctly
- [x] `wiki-usage.skill.md` uses `wiki-requirements/` for wiki-ai projects and `requirements/` for other projects
- [x] `write-features.skill.md` uses `wiki-requirements/` for wiki-ai projects and `requirements/` for other projects
- [x] `write-epics.skill.md` uses `wiki-requirements/` for wiki-ai projects and `requirements/` for other projects
- [x] `prompt-engineering.skill.md` references updated to reflect project-aware paths
- [x] `architecture-document.skill.md` references updated to reflect project-aware paths
- [x] `index.md` Epics and Features tables link to `wiki-requirements/` paths
- [x] The original `requirements/` directory contains a README redirecting to `wiki-requirements/`
- [x] `logs/agent-activity.md` updated for each significant action

# Dependencies

- Existing `requirements/epics/` and `requirements/features/` directories with all current content
- All files in `agents/skills/` that reference `requirements/` paths

# Out of Scope

- Changes to `kb/` directory structure (concepts, decisions, templates, tutorials remain unchanged)
- Changes to `agents/profiles/` files (no profile needs updating for this path change)
- Changes to downstream project code (`src/`, CDK stacks, Lambda handlers)
- Changes to how non-wiki-ai projects handle their requirements

# Notes

**Design principle:** The path detection should be simple and explicit — check if the project is `wiki-ai` (by checking the repo root directory name or a marker file), then use `wiki-requirements/`; otherwise use `requirements/`. This avoids complex configuration and keeps the skills readable.

**Migration order:**
1. Create `wiki-requirements/epics/` and `wiki-requirements/features/`
2. Copy all files from `requirements/epics/` → `wiki-requirements/epics/`
3. Copy all files from `requirements/features/` → `wiki-requirements/features/`
4. Verify internal relative links (`../features/`, `../epics/`) still resolve correctly (they do, since both dirs are under the same parent)
5. Update `index.md` links from `requirements/` to `wiki-requirements/`
6. Update all 5 skill files for project-aware path detection
7. Add a `requirements/README.md` redirecting to `wiki-requirements/` (or remove `requirements/` if clean)
8. Update `logs/agent-activity.md`
