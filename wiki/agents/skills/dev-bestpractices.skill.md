# Development Best Practices Skill

Universal coding standards for all agents. Applies to NodeJS Lambda (`.mjs`), Go Lambda (`.go`), and CDK constructs.

> Cross-references: `lambda-nodejs.skill.md` · `lambda-go.skill.md`

---

## Quick Checklist

Run this gate before marking any task done:

- [ ] All files ≤ 400 lines (blank lines and comments excluded).
- [ ] Every source file has an inline header comment stating its purpose.
- [ ] No hardcoded secrets, credentials, or environment-specific values in source files.
- [ ] All new environment variables documented in the feature file and `README.md`.
- [ ] QA gate passed: `npm run qa:node` and/or `npm run qa:go`, plus `npm run cdk:run:stack` for CDK changes.
- [ ] No `console.log` debugging left in non-handler files; structured logging only in Lambda handlers.
- [ ] All new public functions/methods have at least one test (success + ≥ 1 failure path).
- [ ] No dead code committed (unused imports, commented-out blocks, leftover TODOs).
- [ ] §1 — All names follow conventions (camelCase, PascalCase, UPPER_SNAKE_CASE, snake_case).
- [ ] §2 — Guard clauses used; no deep `if/else` nesting around the happy path.
- [ ] §12 — No hardcoded IDs, names, or config in stacks/constructs/lambdas — all from env vars.
- [ ] §12 — Stack validates all env vars with Joi at synth time; tests verify Joi validation.

---

## §1 Naming Conventions

| Concept | Convention | Example |
|---|---|---|
| Variables and functions | `camelCase` | `createUser`, `userPoolId` |
| Classes / Constructs | `PascalCase` | `ArchrefConstruct`, `UserService` |
| Global constants | `UPPER_SNAKE_CASE` | `MAX_RETRY_COUNT` |
| NodeJS files (`.mjs`) | `camelCase` | `createUser.mjs`, `createUserValidator.mjs` |
| Go files | `snake_case` | `create_user_validator.go` |
| CDK Stack/Construct class files | `PascalCase` | `ArchrefStack.mjs` |
| REST resource paths | `kebab-case` | `/create-user`, `/reset-password` |
| Environment variable names | `UPPER_SNAKE_CASE` | `USER_POOL_ID`, `TABLE_NAME` |

```js
// ✅ correct — NodeJS
const userPoolId = process.env.USER_POOL_ID;
const MAX_RETRIES = 3;
export default class ArchrefConstruct extends Construct { ... }

// ❌ wrong — NodeJS
const user_pool_id = process.env.userPoolId;
const maxretries = 3;
```

---

## §2 Guard Clauses & Early Returns

Validate preconditions at the top of a function and return/throw early. Never nest the happy path inside an `if/else` chain.

```js
// ✅ guard clause — NodeJS
export default async (event) => {
    const { error, value } = schema.validate(JSON.parse(event.body));
    if (error) return { statusCode: 400, body: JSON.stringify({ error: error.message }) };
    return processRequest(value);
};

// ❌ nested happy path — hard to follow
export default async (event) => {
    const { error, value } = schema.validate(JSON.parse(event.body));
    if (!error) {
        // 50 lines of logic deeply nested
    } else {
        return { statusCode: 400, body: JSON.stringify({ error: error.message }) };
    }
};
```

```go
// ✅ guard clause — Go
if req.Body == "" {
    return shared.ErrorResponse(400, "body is required")
}
// happy path continues

// ❌ nesting
if req.Body != "" {
    // all logic nested here
}
```

**Fail fast:** if a required env var is missing, crash immediately with a descriptive message — never default to a wrong value.

---

## §3 File Length & Structure

- Every source file (`.mjs`, `.go`, CDK `.mjs`) must not exceed **400 lines** (blank lines and comments excluded).
- If a file exceeds this limit, split by responsibility (one concern per file).
- Each function/handler/module does **one thing**. If the name contains "and", split it.
- Run independent async operations concurrently — never `await` sequentially when operations are independent:

```js
// ✅ parallel — NodeJS
const [userResult, groupResult] = await Promise.all([createUser(params), getGroup(id)]);

// ❌ sequential when independent — wastes latency
const userResult = await createUser(params);
const groupResult = await getGroup(id);
```

---

## §4 Inline Comments

Every source file **must** open with a header comment:

```go
// create_user.go — User creation logic.
// Pure business logic: validates and builds a domain User.
// No I/O, no AWS SDK imports. Fully testable without mocks.
```

```js
// createUser.mjs — Handler entry point.
// Validates input with Joi, then processes the request.
// Owns request/response transformation for the Lambda.
```

Additional rules:
- Comment non-obvious decisions and architectural choices — write for a future AI agent.
- Extract literals into named constants; a constant name documents intent.
- Do not comment obvious code (`i++; // increment i`).
- No magic numbers or strings inline — extract into named constants.

---

## §5 Error Handling

All errors must be handled explicitly — never swallowed silently.

```js
// ✅ explicit — NodeJS
try {
    const result = await userStore.saveUser(user);
    return { statusCode: 201, body: JSON.stringify(result) };
} catch (err) {
    console.error('saveUser failed:', err.message);
    return { statusCode: 500, body: JSON.stringify({ error: err.message }) };
}

// ❌ swallowed — caller never knows what went wrong
try {
    await userStore.saveUser(user);
} catch (_) { /* ignored */ }
```

```go
// ✅ wrapped error — Go
result, err := client.AdminCreateUser(ctx, input)
if err != nil {
    return fmt.Errorf("AdminCreateUser: %w", err)
}

// ❌ ignored error — silent failure
result, _ := client.AdminCreateUser(ctx, input)
```

Every error returned to an external caller must include:
- A machine-readable status code.
- A human-readable message (no internal stack traces or PII).
- Enough context to reproduce or investigate the problem.

---

## §6 Immutability & Side Effects

- Prefer creating new objects over mutating existing ones.
- Treat function arguments as read-only.
- Never store per-request mutable state in module-level variables inside a Lambda handler.
- Dependency direction: high-level modules depend on interfaces/abstractions, not concrete implementations.

```js
// ✅ new object — NodeJS
const updated = { ...user, updatedAt: new Date().toISOString() };

// ❌ mutating argument
user.updatedAt = new Date().toISOString();
```

```go
// ✅ no module-level mutable per-request state — Go
func handler(req events.APIGatewayProxyRequest) (events.APIGatewayProxyResponse, error) {
    client := cognitoClient // injected via package-level var, set once in init
    ...
}

// ❌ resetting shared state per invocation — race condition under concurrency
var currentUser string
func handler(...) { currentUser = req.Body; ... }
```

---

## §7 Logging

- Add `/* eslint-disable no-console */` only at the top of Lambda handler files.
- Never log secrets, passwords, tokens, or PII.
- Use structured (JSON-compatible) log lines, not freeform strings.

```js
// ✅ structured — NodeJS handler
/* eslint-disable no-console */
console.log(JSON.stringify({ event: 'createUser', email: value.email }));

// ❌ PII risk / unstructured
console.log('Request body:', event.body); // may log passwords or tokens
```

```go
// ✅ structured — Go
log.Printf(`{"event":"createUser","email":"%s"}`, input.Email)

// ❌ unstructured / PII risk
log.Println("full request:", req.Body)
```

---

## §8 Code Review Checklist

### Testing
- Every new function/handler/construct has tests.
- Success path covered; ≥ 1 failure/validation path covered per function.
- Tests do not share state — `beforeEach`/`afterEach` in Jest; `t.Cleanup` in Go.
- No real AWS calls in unit tests — use mocks (Jest `jest.mock()`) or interface injection (Go).
- Coverage: ≥ 90% for NodeJS and Go lambdas; all resource assertions for CDK constructs.

```
// ✅ test name describes behaviour
"should return 400 when email is missing"

// ❌ test name describes implementation
"test validate function line 23"
```

### Security
- Least-privilege IAM: no wildcard `*` on actions or resources unless technically unavoidable (document why).
- `unsafeUnwrap()` used only in CDK constructs at synth time, never in Lambda code.
- All external inputs validated at the Lambda handler boundary (Joi for NodeJS, struct validation for Go).
- No secrets, credentials, or env-specific values hardcoded in source files.

### CDK-specific
- Constructor props validated via static `validate(env, props)` method with Joi.
- Every deployed resource has a `CfnOutput`.
- Construct logical ID naming: `${stage}-${name}Component` (e.g., `dev-archrefRestApi`).
- AWS resource naming: `${stage}-${name}${suffix}` for all AWS resources.
- `/* eslint-disable no-new */` at top of Construct/Stack files.
- Do **not** import `@planck-climate/planck-cdk` in new files — use raw `aws-cdk-lib` constructs (see [`planck-cdk-package.skill.md`](../skills/planck-cdk-package.skill.md) for migration guide).

### NodeJS-specific
- ES Modules only: `import`/`export`; never `require()`.
- `npm run qa:node` (lint + format + tests) passes from `src/`.
- Joi validators defined at module level, not inside request handlers.
- `abortEarly: false` and `stripUnknown: true` in all Joi schemas.
- Env vars validated with Joi at module load time; fail if invalid.

### Go-specific
- `npm run qa:go` (vet + lint + test + sec + vuln) passes from `src/`.
- Binary named `bootstrap` for `PROVIDED_AL2023` runtime.
- `cmd.go` carries `//go:build !unittest` build tag so it is excluded from `go test -tags unittest`.
- Every interface-dependent function accepts the interface, not the concrete client.

---

## §9 Security Rules

1. **Never store secrets in source files or committed env files.** Use AWS Secrets Manager or SSM Parameter Store via the CDK `Secret` construct pattern.
2. **`unsafeUnwrap()` is prohibited in Lambda handler code.** It may only appear in CDK constructs at synthesis time.
3. **Validate all external inputs at the Lambda handler boundary** — Joi for NodeJS, struct validation for Go. Never trust unvalidated input deeper in the stack.
4. **Apply least-privilege IAM.** Grant only the specific actions needed. Never use `*` on actions or resources.
5. **No credentials in code or git-committed files.** Reference secrets by ARN or SSM path only.

---

## §10 Commit Message Standards

Format: `<type>(<scope>): <short description>` (Conventional Commits)

| Type | When to Use |
|---|---|
| `feat` | New feature or Lambda |
| `fix` | Bug fix |
| `refactor` | Code change with no behaviour change |
| `test` | Adding or updating tests |
| `docs` | Documentation only |
| `chore` | Maintenance, dependency update |
| `infra` | CDK infrastructure change |

Rules:
- Subject line ≤ 72 characters; no trailing period.
- Body explains **why**, not what.
- Reference the feature ID (FT-NNN) where applicable.

```
// ✅ correct
feat(createUser): add Cognito user creation Lambda (FT-001)

Implements the createUser handler with Joi validation.
Cognito AdminCreateUser is used instead of direct signup to
enforce admin-only user management.

// ❌ wrong
fixed stuff
```

---

## §11 README Update Standard

Every delivered feature must update `README.md` with the following subsections:

```md
## [Feature Name]

### What It Does
One paragraph describing the feature's purpose and behaviour.

### Deploy Locally
```bash
cd src && npx cdk deploy --all --require-approval never
```

### Run Tests
```bash
cd src && npm run qa:node   # or npm run qa:go
```

### Environment Variables
| Variable | Description | Required |
|---|---|---|
| USER_POOL_ID | Cognito User Pool ID | Yes |
```

---

## §12 Environment Variable Configuration (Env-First Principle)

All stacks, constructs, and Lambda functions **must** read configuration from environment variables. Never hardcode IDs, names, ARNs, or any environment-specific values directly in source files.

### 12.1 No Hardcoding

Every configurable value (resource names, table names, pool IDs, queue URLs, bucket names, etc.) must come from `process.env.*` or from Joi-validated constructor props that themselves originate from env vars at the stack level.

The stack only needs `STAGE` — resource names are derived from it following naming conventions (see §1, CDK-specific). Never pass individual resource names as separate env vars.

```js
// ❌ hardcoded — forbidden
const TABLE_NAME = 'dev-usersTable';

// ❌ individual env vars per resource — unnecessary complexity
const tableName = process.env.TABLE_NAME;

// ✅ only STAGE is needed — construct derives names
const stage = process.env.STAGE;
const tableName = `${stage}-usersTable`;
```

Stacks pass `stage` down to constructs, which generate resource names internally:

```js
// ✅ Stack reads only STAGE, passes stage to constructs
export default class MyStack extends Stack {
    constructor(scope, id, props) {
        super(scope, id, props);
        const env = MyStack.validateEnv();
        new MyConstruct(this, 'MyConstruct', { stage: env.STAGE });
        new AnotherConstruct(this, 'AnotherConstruct', { stage: env.STAGE });
    }
}

// ✅ Construct generates resource names from stage
class MyConstruct extends Construct {
    constructor(scope, id, props) {
        super(scope, id, props);
        const { stage } = props;
        const bucketName = `${stage}-project-bucket`;  // e.g. "dev-project-bucket"
        const tableName  = `${stage}-usersTable`;       // e.g. "dev-usersTable"
        // ... create resources with these names
    }
}
```

### 12.2 Joi Validation at Stack Synth Time

Every Stack **must** define a static `validateEnv()` method that validates all required env vars with Joi at synthesis time. If validation fails, the stack throws — preventing deployment with missing or invalid configuration.

```js
// ✅ Stack validates env vars with Joi
import Joi from 'joi';

export default class MyStack extends Stack {
    static validateEnv() {
        const schema = Joi.object({
            STAGE: Joi.string().valid('dev', 'stg', 'prod').required(),
        }).options({ abortEarly: false });

        const { error, value } = schema.validate(process.env);
        if (error) {
            throw new Error(
                `❌ Stack env var validation failed:\n${error.details
                    .map((d) => `  - ${d.message}`)
                    .join('\n')}`
            );
        }
        return value;
    }
}

// Called at the top of the constructor:
constructor(scope, id, props) {
    super(scope, id, props);
    const env = MyStack.validateEnv(); // throws if STAGE is missing/wrong
    // ... use env.STAGE to derive resource names
}
```

> **This is intentional.** If env vars are missing, the deployment must fail immediately with a clear error message. The operator then sets the correct variables and retries.

### 12.3 Testing — Mocked Env Vars + Joi Validation Coverage

Unit tests **must** mock env vars and verify that the Joi `validateEnv()` method properly catches each missing or invalid variable.

```js
// ✅ Test validates that missing env vars throw
describe('MyStack.validateEnv', () => {
    const OLD_ENV = process.env;

    beforeEach(() => {
        jest.resetModules();
        process.env = { ...OLD_ENV };
        delete process.env.STAGE;
    });

    afterEach(() => {
        process.env = OLD_ENV;
    });

    it('should throw when STAGE is missing', () => {
        delete process.env.STAGE;
        expect(() => MyStack.validateEnv()).toThrow('STAGE');
    });

    it('should throw when STAGE is invalid', () => {
        process.env.STAGE = 'invalid';
        expect(() => MyStack.validateEnv()).toThrow('STAGE');
    });

    it('should pass when STAGE is valid', () => {
        process.env.STAGE = 'dev';
        expect(() => MyStack.validateEnv()).not.toThrow();
    });
});
```

Key testing rules for env var validation:
- Every required env var must have at least one test proving it triggers a validation error when missing.
- `STAGE`-specific valid values (e.g., only `dev`, `stg`, `prod`) must have a test for invalid values.
- Only `STAGE` is needed at the stack level — resource names are derived internally by constructs.
- Tests must use `jest.resetModules()` + `beforeEach`/`afterEach` to restore `process.env` and avoid cross-test pollution.
