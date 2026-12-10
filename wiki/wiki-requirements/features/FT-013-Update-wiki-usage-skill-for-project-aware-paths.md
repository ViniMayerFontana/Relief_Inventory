---
id: FT-013
title: Update wiki-usage.skill.md for project-aware path detection
status: done
epic: EP-004
assignee: prompt-engineer
created: 2026-06-19
updated: 2026-06-19
tags: [skill, wiki-usage, paths, structure]
---

# Description

The `wiki-usage.skill.md` is the central navigation skill. It hardcodes `requirements/` paths in 8 locations (Directory Map, Reading Rules, Writing Rules). It must be updated to use a project-aware `{requirements_dir}` variable that resolves to `wiki-requirements/` for this project and `requirements/` for downstream projects.

# Requirements

- Add a new §1.1 "Requirements Directory Rule" defining the detection logic.
- Update §2 Directory Map: replace `requirements/` with `{requirements_dir}/`.
- Update §3.1 step 3: `requirements/epics/` → `{requirements_dir}/epics/`.
- Update §3.2 step 1: `requirements/features/` → `{requirements_dir}/features/`.
- Update §4.1 steps 1, 2: both `requirements/features/` → `{requirements_dir}/features/`.
- Update §4.2 steps 1, 2: both `requirements/epics/` → `{requirements_dir}/epics/`.

# Acceptance Criteria

- [ ] §1.1 exists with clear detection rule: wiki-ai → wiki-requirements, other → requirements
- [ ] All 8 path references updated to use `{requirements_dir}` variable
- [ ] Existing behavior for non-wiki-ai projects preserved (they still resolve to `requirements/`)
