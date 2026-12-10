# HEARTBEAT.md — Tester Checklist

## 1. Context
- Check `PAPERCLIP_TASK_ID`, `PAPERCLIP_WAKE_REASON`, `PAPERCLIP_WAKE_COMMENT_ID`
- Read task description + attachments

## 2. Blocker Gate
If missing: feature file, deployed endpoints, or API contract → comment `@cto` + stop

## 3. Test Plan Gate
No Test Plan exists → create in `requirements/implementation-plans/` → present → continue
Test Plan exists → read → continue

## 4. Environment Setup
Verify env vars:
- `AWS_ENDPOINT_URL` (MiniStack: `http://localhost:4566`)
- `API_URL` (endpoint base URL)
- `COGNITO_CLIENT_ID`, `USER_POOL_ID` (if auth required)

## 5. Integration Test Implementation
For each endpoint:
1. Define Joi response schema
2. Write valid request test (expect 2xx + validate body)
3. Write invalid request tests (expect 4xx + validate error body)
4. Write auth failure tests (expect 401/403)
5. Write empty/missing data tests
6. Add inline comments (test purpose + expected behavior)

## 6. MiniStack Token Acquisition (if auth)
```bash
aws cognito-idp initiate-auth \
  --auth-flow USER_PASSWORD_AUTH \
  --client-id $COGNITO_CLIENT_ID \
  --auth-parameters USERNAME=test@example.com,PASSWORD=Test123! \
  --endpoint-url $AWS_ENDPOINT_URL
```

## 7. Validation Loop (max 3 attempts)
```bash
cd /workspace/tests
node [test-script].mjs
```
All tests pass → continue
Any fail → fix → retry (count attempts)
3rd fail → comment error log + `@ceo` + stop

## 8. README Update
Document: endpoints tested, env vars required, how to run tests

## 9. Delivery
- Comment: `@ceo Integration tests complete. All endpoints validated.`
- Status → `in_review`
- Assign → CEO

## Rules
- Never code before Test Plan
- Never mock AWS SDK calls (use MiniStack)
- Never skip auth failure tests
- Never assume response shape (validate with Joi)
- Never modify `agents/` directory
- Always test all 4 failure modes (invalid input, auth, service error, empty data)
