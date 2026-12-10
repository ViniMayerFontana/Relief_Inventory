---
id: FT-017
title: Replace axios with native fetch and add axios prohibition
status: backlog
epic: EP-005
assignee: prompt-engineer
created: 2026-06-19
updated: 2026-06-19
tags: [cleanup, nodejs, axios, fetch]
---

# Description

All Node.js HTTP clients must use the native `fetch` API (available since Node.js 18) instead of `axios`. Currently `axios` is used in `tester.profile.md` for integration test scripts. This feature replaces all `axios` usage with native `fetch` and adds an explicit prohibition rule against `axios` to the central `nodejs.skill.md`.

# Requirements

- Replace `axios` with native `fetch` in all code examples within `agents/profiles/tester.profile.md`.
- Add an explicit prohibition rule in `agents/skills/nodejs.skill.md` stating that `axios` is not allowed — use native `fetch` instead.
- Update the HTTPS client reference in `tester.profile.md` from `axios` to `fetch`.

# Acceptance Criteria

- [ ] `grep -ri axios agents/` returns zero matches
- [ ] All HTTP request examples in `tester.profile.md` use native `fetch()` instead of `axios.post()` / `axios.get()`
- [ ] `nodejs.skill.md` includes a rule prohibiting `axios` and directing to native `fetch`

# Dependencies

- None

