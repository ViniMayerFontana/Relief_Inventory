---
id: FT-016
title: Remove PAPERCLIP_NODE_MAX_OLD_SPACE_SIZE from archref-2_0.skill.md
status: backlog
epic: EP-005
assignee: prompt-engineer
created: 2026-06-19
updated: 2026-06-19
tags: [cleanup, archref, env-vars]
---

# Description

The `archref-2_0.skill.md` references `PAPERCLIP_NODE_MAX_OLD_SPACE_SIZE` in the PaperClipAI configuration section. This env var is no longer used and must be removed to prevent confusion and stale documentation.

# Requirements

- Remove the `PAPERCLIP_NODE_MAX_OLD_SPACE_SIZE` reference from the PaperClipAI Container section in `agents/skills/archref-2_0.skill.md`.
- Keep the `PAPERCLIPAI_PORT` and Postgres default references intact — only the max-old-space-size reference is removed.

# Acceptance Criteria

- [ ] `grep -r PAPERCLIP_NODE_MAX_OLD_SPACE_SIZE agents/` returns zero matches
- [ ] The PaperClipAI sentence reads cleanly without the removed variable

# Dependencies

- None

