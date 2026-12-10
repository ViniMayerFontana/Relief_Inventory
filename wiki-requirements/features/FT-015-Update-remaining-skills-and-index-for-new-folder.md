---
id: FT-015
title: Update remaining skills and index.md for new folder structure
status: done
epic: EP-004
assignee: prompt-engineer
created: 2026-06-19
updated: 2026-06-19
tags: [skill, index, prompt-engineering, architecture-document]
---

# Description

Two remaining skill files reference `requirements/` paths: `prompt-engineering.skill.md` (in the Gather Context table) and `architecture-document.skill.md` (in the Pre-Document Checklist). Additionally, `index.md` should note the new `wiki-requirements/` folder. These must be updated for consistency.

# Requirements

- Update `prompt-engineering.skill.md` §3 Step 1 table: `requirements/features/FT-XXX` → `{requirements_dir}/features/FT-XXX` with a reference to `wiki-usage.skill.md §1.1` for resolution.
- Update `architecture-document.skill.md` §3 Pre-Document Checklist: `requirements/features/` → `{requirements_dir}/features/` with a reference to `wiki-usage.skill.md §1.1`.
- Update `index.md` Requirements section header to note the new `wiki-requirements/` folder.

# Acceptance Criteria

- [ ] `prompt-engineering.skill.md` path reference updated with `{requirements_dir}` and cross-reference
- [ ] `architecture-document.skill.md` path reference updated with `{requirements_dir}` and cross-reference
- [ ] `index.md` Requirements section notes that files are under `wiki-requirements/`
