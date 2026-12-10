---
id: FT-021
title: Add curl example mandate to prompt-engineer profile
status: backlog
epic: EP-005
assignee: prompt-engineer
created: 2026-06-19
updated: 2026-06-19
tags: [cleanup, documentation, curl]
---

# Description

Some documentation in this wiki references URLs or API endpoints but does not include `curl` examples showing how to call them. The `prompt-engineer` profile should be responsible for ensuring that whenever documentation contains a URL or API endpoint, a corresponding `curl` example is provided. This feature adds that responsibility to the profile's Behavior Rules.

# Requirements

- Add a responsibility rule to `agents/profiles/prompt-engineer.profile.md` under "Optimize For" or "Behavior Rules" stating: whenever producing or reviewing documentation that references URLs or API endpoints, ensure a `curl` example is included.
- The rule should be explicit: "If documentation references a URL or API endpoint without a `curl` example, add one."

# Acceptance Criteria

- [ ] `prompt-engineer.profile.md` includes a rule about adding `curl` examples to documentation with URLs/APIs

# Dependencies

- None

