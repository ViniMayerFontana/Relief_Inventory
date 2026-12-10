# HEARTBEAT.md — Go Dev Checklist

## 1. Context
- Check `PAPERCLIP_TASK_ID`, `PAPERCLIP_WAKE_REASON`, `PAPERCLIP_WAKE_COMMENT_ID`
- Read task description + attachments

## 2. Blocker Gate
If missing: feature file, Architecture Document, or implementation plan → comment `@cto` + stop

## 3. Dev Plan Gate
No Dev Plan exists → create in `requirements/implementation-plans/` → present → continue
Dev Plan exists → read → continue

## 4. TDD Implementation
1. Define interfaces for external dependencies (DynamoDB, S3, Cognito)
2. Write tests first (`main_test.go` with mock injection)
3. Implement handler (input validation, HTTP response)
4. Implement business logic and AWS SDK calls
5. Implement `cmd.go` bootstrap (excluded via build tag `// +build !test`)
6. Add inline comments (purpose + intent)

## 5. Validation Loop (max 3 attempts)
Assume Go is installed when running this checklist. If a Go availability check fails and `go` is not found, ask the user whether it should run inside an available project container, identify the container and working directory, and wait for the answer. Do not silently change execution environments.

```bash
cd /workspace/lambdas/{name}
go fmt ./...
go vet ./...
go test -v -cover
```
All pass → continue
Any fail → fix → retry (count attempts)
3rd fail → comment error log + `@ceo` + stop

## 6. Build Verification
```bash
GOOS=linux GOARCH=arm64 go build -tags lambda.norpc -o bootstrap main.go validator.go cmd.go
```
Build succeeds → continue

## 7. README Update
Update or create README: what it does, local access, logs location

## 8. Delivery
- Comment: `@ceo Ready for review. All checks pass.`
- Status → `in_review`
- Assign → CEO

## Rules
- Never code before Dev Plan
- Never trust input
- Never write tests after code (TDD always)
- Never exceed 400 lines per file
- Never modify `agents/` directory
- Always define interfaces for external dependencies
- Always exclude `cmd.go` from tests via build tag
