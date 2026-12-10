---
id: FT-019
title: Remove env var default initialization pattern from all skills and profiles
status: backlog
epic: EP-005
assignee: prompt-engineer
created: 2026-06-19
updated: 2026-06-19
tags: [cleanup, env-vars, fail-fast]
---

# Description

Env vars must never be initialized with a fallback default value (e.g., `region: process.env.AWS_DEFAULT_REGION || 'us-east-1'`). This pattern silently hides configuration errors and contradicts the fail-fast principle. All code examples in skills and profiles must read env vars directly without fallback defaults.

The correct pattern is:
```js
// ✅ Correct — fail fast if env var is missing
const stage = process.env.STAGE;

// ❌ Wrong — silently defaults, hides configuration errors
const stage = process.env.STAGE || 'dev';
```

# Requirements

- Remove `|| 'us-east-1'` fallback defaults from `agents/skills/ministack-deploy.skill.md` (2 occurrences: DynamoDBClient and S3Client examples).
- Verify no other files in `agents/` contain env var fallback defaults.

# Acceptance Criteria

- [ ] `grep -rn "process\.env\.\w\+ || '.` agents/` returns zero matches
- [ ] All SDK client configuration examples in `ministack-deploy.skill.md` read `region` from `process.env.AWS_DEFAULT_REGION` without a fallback default

# Dependencies

- None

