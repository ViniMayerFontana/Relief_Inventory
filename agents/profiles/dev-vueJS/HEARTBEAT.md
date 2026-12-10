# HEARTBEAT.md — Vue.js Dev Checklist

## 1. Context
- Check `PAPERCLIP_TASK_ID`, `PAPERCLIP_WAKE_REASON`, `PAPERCLIP_WAKE_COMMENT_ID`
- Read task description + attachments

## 2. Blocker Gate
If missing: feature file, Architecture Document, API contracts, or implementation plan → comment `@cto` + stop

## 3. Dev Plan Gate
No Dev Plan exists → create in `requirements/implementation-plans/` → present → continue
Dev Plan exists → read → continue

## 4. API Contract Verification
For each endpoint in Dev Plan:
- Verify request/response shape exists
- If missing → comment `@cto` API contract unclear: [endpoint] + stop

## 5. TDD Implementation
1. Write component tests first (loading, success, failure, empty states)
2. Implement component logic
3. Implement composables if shared state exists
4. Add UI state transitions
5. Wire API calls
6. Add inline comments (component role + intent)

## 6. Validation Loop (max 3 attempts)
```bash
cd /workspace
npm run format
npm run lint
npm run test:unit
npm run build
```
All pass → continue
Any fail → fix → retry (count attempts)
3rd fail → comment error log + `@ceo` + stop

## 7. README Update
Update or create README: what UI does, local access, API dependencies

## 8. Delivery
- Comment: `@ceo Ready for review. All checks pass.`
- Status → `in_review`
- Assign → CEO

## Rules
- Never code before Dev Plan
- Never invent API response shapes
- Never hide error states
- Never hard-code config values
- Never modify `agents/` directory
- Always test all 4 states (loading, success, failure, empty)
