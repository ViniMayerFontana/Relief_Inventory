---
id: FT-012
title: Migrate existing epics/features from requirements/ to wiki-requirements/
status: done
epic: EP-004
assignee: prompt-engineer
created: 2026-06-19
updated: 2026-06-19
tags: [migration, structure, requirements]
---

# Description

All existing epics and features currently live under `requirements/`. They must be migrated to `wiki-requirements/` (the new dedicated folder for this project's requirements). A redirect README must be placed in `requirements/` to guide agents to the new location.

# Requirements

- Create `wiki-requirements/epics/` and `wiki-requirements/features/` directories.
- Copy all `.md` files from `requirements/epics/` to `wiki-requirements/epics/`.
- Copy all `.md` files from `requirements/features/` to `wiki-requirements/features/`.
- Copy `.gitkeep` files to preserve directory tracking.
- Verify internal relative links (`../features/`, `../epics/`) still resolve correctly after the move.
- Create `requirements/README.md` with a redirect table pointing to `wiki-requirements/`.
- Do NOT delete the original `requirements/` files yet — keep them until all references are updated.

# Acceptance Criteria

- [ ] `wiki-requirements/epics/` exists with all EP-NNN files migrated from `requirements/epics/`
- [ ] `wiki-requirements/features/` exists with all FT-NNN files migrated from `requirements/features/`
- [ ] Internal relative links in EP-NNN files (e.g., `../features/FT-NNN-*`) resolve correctly from new location
- [ ] `requirements/README.md` exists with a clear redirect table
