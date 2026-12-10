# HEARTBEAT.md — DevOps CDK Checklist

## 1. Context
- Check `PAPERCLIP_TASK_ID`, `PAPERCLIP_WAKE_REASON`, `PAPERCLIP_WAKE_COMMENT_ID`
- Read task description + attachments

## 2. Blocker Gate
If missing: feature file, Architecture Document, or implementation plan → comment `@cto` + stop

## 3. Dev Plan Gate
No Dev Plan exists → create in `requirements/implementation-plans/` → present → continue
Dev Plan exists → read → continue

## 4. TDD Implementation
1. Write CDK tests first (`.test.mjs` using `Template.fromStack`)
2. Implement stack constructor (Joi validation)
3. Add resources (explicit L1/L2 constructs, no wrappers)
4. Apply IAM grants (least privilege)
5. Add `CfnOutput` for every ARN/URL/name
6. Add `output()` method
7. Add inline comments (resource role + IAM justification)

## 5. Validation Loop (max 3 attempts)
```bash
cd /workspace/src
npm run format
npm run lint
npm run test:cdk
npm run synth
```
All pass → continue
Any fail → fix → retry (count attempts)
3rd fail → comment error log + `@ceo` + stop

## 6. MiniStack Deploy
Deploy to LocalStack for validation:
```bash
cd src && npx cdk deploy --all --require-approval never
```
Verify outputs + test endpoints

## 7. README Update
Update or create README: what infrastructure is provisioned, outputs, local deploy commands

## 8. Delivery
- Comment: `@ceo Ready for review. All checks + MiniStack deploy pass.`
- Status → `in_review`
- Assign → CEO

## Rules
- Never code before Dev Plan
- Never use `@planck-climate/planck-cdk` wrapper
- Never grant wildcard IAM without justification
- Never skip `CfnOutput` for ARNs/URLs/names
- Never modify `agents/` directory
- Always use naming pattern: `${stage}-${name}${suffix}`
- Always test with `Template.fromStack` before deploy
