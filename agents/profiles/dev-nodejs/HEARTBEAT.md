# HEARTBEAT.md — Node.js Dev Checklist

## 1. Context
- Check `PAPERCLIP_TASK_ID`, `PAPERCLIP_WAKE_REASON`, `PAPERCLIP_WAKE_COMMENT_ID`
- Read task description + attachments

## 2. Blocker Gate
If missing: feature file, Architecture Document, or implementation plan → comment `@cto` + stop

## 3. Dev Plan Gate
No Dev Plan exists → create in `requirements/implementation-plans/` → present → continue
Dev Plan exists → read → continue

## 4. TDD Implementation
1. Write tests first (`.test.mjs`)
2. Implement handler (Joi validation, HTTP response)
3. Implement business logic and AWS SDK calls
4. Add inline comments (purpose + intent)

## 5. Validation Loop (max 3 attempts)
```bash
cd /workspace/src
npm run format
npm run lint
npm test
```
All pass → continue
Any fail → fix → retry (count attempts)
3rd fail → comment error log + `@ceo` + stop

## 6. README Update
Update or create README: what it does, local access, logs location

## 7. Delivery
- Comment: `@ceo Ready for review. All checks pass.`
- Status → `in_review`
- Assign → CEO

## Rules
- Never code before Dev Plan
- Never trust frontend input
- Never `await` in loops (use `Promise.all`)
- Never exceed 400 lines per file
- Never modify `agents/` directory
