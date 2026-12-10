---
id: FT-014
title: Update write-features.skill.md and write-epics.skill.md for project-aware paths
status: done
epic: EP-004
assignee: prompt-engineer
created: 2026-06-19
updated: 2026-06-19
tags: [skill, write-features, write-epics, paths]
---

# Description

Both `write-features.skill.md` and `write-epics.skill.md` hardcode `requirements/` paths in their pre-creation checklists and creation steps. They must be updated to use a project-aware `{requirements_dir}` variable consistent with `wiki-usage.skill.md §1.1`.

# Requirements

- Add §0 "Requirements Directory Rule" to `write-features.skill.md` with detection logic.
- Update §2 step 2: `requirements/epics/` → `{requirements_dir}/epics/`.
- Update §2 step 4: `requirements/features/` → `{requirements_dir}/features/`.
- Update §3 step 1: `requirements/features/` → `{requirements_dir}/features/`.
- Update §3 step 8: `requirements/epics/` → `{requirements_dir}/epics/`.
- Add §0 "Requirements Directory Rule" to `write-epics.skill.md` with detection logic.
- Update §2 step 1: `requirements/epics/` → `{requirements_dir}/epics/`.
- Update §2 step 3: `requirements/epics/` → `{requirements_dir}/epics/`.
- Update §3 step 1: `requirements/epics/` → `{requirements_dir}/epics/`.

# Acceptance Criteria

- [ ] All 4 path references in `write-features.skill.md` updated to `{requirements_dir}`
- [ ] All 3 path references in `write-epics.skill.md` updated to `{requirements_dir}`
- [ ] Both skills have a §0 Requirements Directory Rule section
