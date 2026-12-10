# Tests E2E with MiniStack Skill

Reusable skill for any agent planning and writing end-to-end tests that exercise the full HTTP round-trip against MiniStack — from HTTP request through API Gateway to Lambda and any downstream services (AWS or external HTTP APIs).

> Cross-references: `ministack-deploy.skill.md` (deployment, connectivity, env vars, mock services) · `tests-lambda-nodejs.skill.md` (unit test patterns) · `dev-bestpractices.skill.md` (universal coding standards)

---

## 1. When to Use This Skill

- Validating that a deployed or locally-running API endpoint works correctly end-to-end.
- Testing the full chain: HTTP request → API Gateway → Lambda → AWS service (DynamoDB, Cognito, S3, etc.) → response.
- Testing the full chain: HTTP request → API Gateway → Lambda → external HTTP API (Deepseek, OpenAI, etc.) → response.
- Verifying authentication flows (Cognito token acquisition, protected endpoint access, auth failure).
- Creating structured integration test scripts that run standalone against MiniStack.
- Producing a test report after all E2E scenarios have been executed.

---

## 2. Architecture Overview

E2E tests validate the complete HTTP round-trip. Two architectures are relevant:

### 2.1 Production Architecture

```mermaid
flowchart LR
    User[User / Client] --> APIGateway[AWS API Gateway]
    APIGateway --> Lambda[Lambda]
    Lambda --> AWS[AWS Services<br/>DynamoDB, Cognito, S3, …]
    Lambda --> ExternalAPI[External HTTP API<br/>Deepseek, OpenAI, …]
```

In production, the Lambda calls real AWS services and real external HTTP APIs.

### 2.2 Local / MiniStack Architecture

```mermaid
flowchart LR
    Agent[Agent / Tester] --> MiniGW[MiniStack API Gateway]
    MiniGW --> Lambda[Lambda<br/>same code]
    Lambda --> MiniStack[MiniStack<br/>DynamoDB, Cognito, S3, …]
    Lambda --> MockAPI[Mock Server<br/>Deepseek mock, …]
```

In the local environment:
- **AWS services** are emulated by MiniStack (`ministack:4566`).
- **External HTTP APIs** are emulated by a lightweight Node.js mock server running inside `paperclipai`.
- The Lambda code is identical — only the **environment variables** change (e.g. `DEEPSEEK_API_URL` points to the mock instead of the real API).

---

## 3. Planning E2E Tests

Before writing any test code, produce an E2E test plan. Follow the structure defined in the Tester profile's Dev Plan template:

### 3.1 Test Plan Structure

```
## E2E Test Plan — [Feature Name]

### 1. Objective
What system behaviour is being validated end-to-end? Mention the API endpoints, AWS services involved, and risk being mitigated.

### 2. Environment
- MiniStack (docker-compose) or deployed stage
- Required env vars: API_URL, COGNITO_CLIENT_ID, USER_POOL_ID, etc.
- API Gateway base URL (retrieve via `awslocal apigateway get-rest-apis`)

### 3. Test Inventory
| Script | Endpoint | Flow |
|--------|----------|------|
| `validate-create-user.mjs` | `POST /users` | Create user with valid/invalid payload |
| `validate-login.mjs` | `POST /login` | Authenticate and receive JWT |

### 4. Test Cases
For each endpoint, document:

| Scenario | Method | Path | Auth | Input | Expected Status | Expected Body |
|----------|--------|------|------|-------|-----------------|---------------|
| Create user successfully | POST | /users | No | `{ email, name }` | 201 | `{ data: { userId } }` |
| Create user with missing email | POST | /users | No | `{ name }` | 400 | `{ error }` |
| List users without token | GET | /users | No | — | 401 | `{ message }` |
| List users with valid token | GET | /users | Bearer | — | 200 | `{ data: [...] }` |

### 5. Joi Response Schemas
List each Joi schema to define, the endpoint it validates, and all required fields.

### 6. Implementation Steps
Ordered list of script creation steps.

### 7. Validation Commands
How to run the scripts and verify results.
```

---

## 4. Anatomy of an E2E Test Script

Each E2E test is a standalone Node.js `.mjs` script that:
1. Reads configuration from environment variables.
2. Sends real HTTP requests using native `fetch`.
3. Validates the response shape with Joi schemas.
4. Logs pass/fail per test case.
5. Exits with code `0` (all pass) or `1` (any failure).

### 4.1 Basic Script Template

```js
// validate-{endpoint}.mjs
import Joi from 'joi';

const API_URL = process.env.API_URL;
if (!API_URL) throw new Error('API_URL env var is required');

const successSchema = Joi.object({ data: Joi.object().required() });
const errorSchema = Joi.object({ error: Joi.string().required() }).unknown(true);

let passed = 0;
let failed = 0;

const assert = (name, ok, detail = '') => {
    console.log(`${ok ? '✅ PASS' : '❌ FAIL'}: ${name}${detail ? ` — ${detail}` : ''}`);
    ok ? passed++ : failed++;
};

const run = async () => {
    const okRes = await fetch(`${API_URL}/users`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ email: 'test@example.com', name: 'Test User' }),
    });
    assert('POST /users returns 201', okRes.status === 201, `Got ${okRes.status}`);
    const okBody = await okRes.json();
    assert('POST /users success schema', !successSchema.validate(okBody).error);

    const badRes = await fetch(`${API_URL}/users`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ name: 'No Email' }),
    });
    assert('POST /users invalid payload returns 400', badRes.status === 400, `Got ${badRes.status}`);
    const badBody = await badRes.json();
    assert('POST /users error schema', !errorSchema.validate(badBody).error);

    console.log(`Results: ${passed} passed, ${failed} failed`);
    process.exit(failed > 0 ? 1 : 0);
};

run();
```

---

## 5. Authentication Flow (Cognito on MiniStack)

Before testing protected endpoints, obtain a JWT token via the login endpoint:

### 5.1 Login Helper Pattern

```js
// login-helper.mjs — reusable module for obtaining Cognito tokens
const API_URL = process.env.API_URL;
const TEST_EMAIL = process.env.TEST_EMAIL;
const TEST_PASSWORD = process.env.TEST_PASSWORD;

if (!TEST_EMAIL) throw new Error('TEST_EMAIL env var is required');
if (!TEST_PASSWORD) throw new Error('TEST_PASSWORD env var is required');

export const login = async () => {
    const res = await fetch(`${API_URL}/login`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ email: TEST_EMAIL, password: TEST_PASSWORD }),
    });

    if (!res.ok) {
        throw new Error(`Login failed: ${res.status} ${res.statusText}`);
    }

    const body = await res.json();
    const idToken = body?.data?.IdToken || body?.IdToken;
    if (!idToken) throw new Error('No IdToken in login response');
    return idToken;
};
```

### 5.2 Using the Token in Tests

```js
import { login } from './login-helper.mjs';

const idToken = await login();
const authHeaders = {
    'Content-Type': 'application/json',
    'Authorization': `Bearer ${idToken}`,
};

// Test protected endpoint
const res = await fetch(`${API_URL}/users`, { headers: authHeaders });
```

### 5.3 Testing Auth Failure

```js
// Without token — expect 401
const resNoAuth = await fetch(`${API_URL}/users`);
assert('GET /users without token returns 401', resNoAuth.status === 401);

// With invalid token — expect 401
const resBadAuth = await fetch(`${API_URL}/users`, {
    headers: { Authorization: 'Bearer invalid-token' },
});
assert('GET /users with bad token returns 401', resBadAuth.status === 401);
```

---

## 6. Running E2E Tests Against MiniStack

### 6.1 Prerequisites

Ensure MiniStack is running and the stack is deployed:

| Step | Scope | Command |
|------|-------|---------|
| Verify health | **🤖 Agent** | `curl -f http://ministack:4566/health` |
| Bootstrap CDK | **🤖 Agent** | `cdklocal bootstrap` |
| Deploy stack | **🤖 Agent** | `cdklocal deploy --all --require-approval never` |
| Get API URL | **🤖 Agent** | `awslocal apigateway get-rest-apis` |

### 6.2 API Gateway URL Resolution

After deployment, resolve the API Gateway invoke URL:

```bash
# List APIs and get the API ID
awslocal apigateway get-rest-apis

# Construct the URL
# From inside paperclipai:
# http://ministack:4566/restapis/{api-id}/local/_user_request_/{path}
```

### 6.3 Environment Variables

```env
API_URL=http://ministack:4566/restapis/<api-id>/local/_user_request_
COGNITO_CLIENT_ID=<client-id>
USER_POOL_ID=<pool-id>
TEST_EMAIL=test@paperclip.ai
TEST_PASSWORD=Test@123
STAGE=local
```

### 6.4 Running the Scripts

```bash
# Run a single E2E test script
node validate-create-user.mjs

# Run all E2E tests
for script in validate-*.mjs; do
    echo "=== Running $script ==="
    node "$script" || echo "FAILED: $script"
done
```

---

## 7. External API Mock Servers

When a Lambda calls an external HTTP API (such as Deepseek, OpenAI, etc.), the local E2E test must replace that external service with a lightweight mock server. The mock runs inside the `paperclipai` container alongside MiniStack.

### 7.1 How It Works

The Lambda reads the external API URL from an environment variable (e.g. `DEEPSEEK_API_URL`).

| Environment | `DEEPSEEK_API_URL` value |
|---|---|
| **Production** | `https://api.deepseek.com/v1` (real) |
| **Local / MiniStack** | `http://localhost:<mock-port>` (mock inside container) |

The Lambda code is identical in both environments — only the env var changes.

### 7.2 Mock File Location

All mock server implementations **must** be placed in the `src/mocks/` folder. This keeps mocks separate from test scripts and makes them reusable across multiple E2E tests.

```
src/mocks/
├── external-service-mock.mjs   # Reference example — generic HTTP mock
└── mock-<service-name>.mjs      # Your mock server (follow this pattern)
```

> See `src/mocks/external-service-mock.mjs` for a complete working example of a mock server.

### 7.3 Creating a Mock Server

Create a standalone Node.js `.mjs` script inside `src/mocks/` using the built-in `http` module. No external dependencies required.

```js
// src/mocks/mock-deepseek-server.mjs
import http from 'node:http';

const PORT = Number(process.env.MOCK_PORT);
if (!PORT) throw new Error('MOCK_PORT env var is required');

const server = http.createServer((req, res) => {
    if (req.method === 'POST' && req.url === '/v1/chat/completions') {
        res.writeHead(200, { 'Content-Type': 'application/json' });
        res.end(JSON.stringify({ choices: [{ message: { content: 'mock-response' } }] }));
        return;
    }

    res.writeHead(404, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify({ error: 'Not found', path: req.url }));
});

server.listen(PORT, '0.0.0.0', () => console.log(`mock listening on :${PORT}`));
```

### 7.4 Starting and Stopping the Mock

The mock server runs as a **background process** inside the `paperclipai` container.

```bash
# Start the mock server in the background
node mock-deepseek-server.mjs &
MOCK_PID=$!
echo "Mock server PID: $MOCK_PID"

# Verify it is responding
curl -f http://localhost:3099/v1/chat/completions

# Run E2E tests (the Lambda's DEEPSEEK_API_URL must point to http://localhost:3099)
DEEPSEEK_API_URL=http://localhost:3099 node validate-ai-flow.mjs

# Stop the mock server
kill $MOCK_PID 2>/dev/null
```

### 7.5 Passing the Mock URL to the Lambda

When deploying to MiniStack, set the Lambda's environment variable to point to the mock:

```bash
# Retrieve the Lambda name
awslocal lambda list-functions

# Update the Lambda env var to point to the mock
awslocal lambda update-function-configuration \
    --function-name local-myFunction \
    --environment "Variables={DEEPSEEK_API_URL=http://localhost:3099,STAGE=local}"
```

> **Note:** Inside the `paperclipai` container, `localhost` resolves to the container itself, so the mock server running on port 3099 is reachable as `http://localhost:3099`.

### 7.6 E2E Test Example with Mock Dependency

```js
// validate-ai-flow.mjs
import Joi from 'joi';

const API_URL = process.env.API_URL;
if (!API_URL) throw new Error('API_URL env var is required');

const successSchema = Joi.object({
    data: Joi.object({
        summary: Joi.string().required(),
        tokensUsed: Joi.number().integer().min(1).required(),
    }).required(),
});

const run = async () => {
    const res = await fetch(`${API_URL}/analyze`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ text: 'Sample input for AI analysis' }),
    });
    if (res.status !== 200) throw new Error(`Expected 200, got ${res.status}`);
    const body = await res.json();

    const { error } = successSchema.validate(body, { stripUnknown: true });
    if (error) throw error;
    console.log('PASS: AI flow with mock dependency');
};

run();
```

### 7.7 Startup Sequence

The correct startup order is critical:

```
1. Verify MiniStack health         (agent: curl -f http://ministack:4566/health)
2. Start the mock server           (agent: node mock-deepseek-server.mjs &)
3. Verify mock server health       (agent: curl -f http://localhost:3099/v1/chat/completions)
4. Bootstrap CDK (first time)      (agent: cdklocal bootstrap)
5. Deploy the stack                (agent: cdklocal deploy --all --require-approval never)
6. Set Lambda env vars for mock    (agent: awslocal lambda update-function-configuration ...)
7. Run E2E tests                   (agent: node validate-ai-flow.mjs)
8. Stop mock server                (agent: kill $MOCK_PID)
```

---

## 8. Minimal Full-Flow Checklist

Instead of a second large script template, implement the full flow by composing sections 4, 5, and 7 in this order:

1. Login and capture `IdToken`.
2. Call one protected write endpoint (for example `POST /users`) and validate success schema.
3. Call one protected read endpoint (for example `GET /users`) and validate success schema.
4. Call one protected endpoint without token and assert `401` or `403`.
5. Print summary and exit with `1` if any assertion failed.

---

## 9. Test Report

After all E2E scripts have run, produce a structured report:

```markdown
## E2E Test Report — [Feature Name] — [Date]

### Summary
| Metric | Value |
|--------|-------|
| Tests passed | X |
| Tests failed | Y |
| Target environment | MiniStack (local) |
| API Gateway URL | `http://ministack:4566/restapis/<api-id>/local/_user_request_` |

### Results
| Script | Endpoint | Passed | Failed |
|--------|----------|--------|--------|
| `validate-create-user.mjs` | POST /users | 3 | 0 |
| `validate-login.mjs` | POST /login | 2 | 0 |
| `validate-full-flow.mjs` | Full flow | 6 | 0 |

### Failed Cases
| Script | Scenario | Error |
|--------|----------|-------|
| — | — | — |
```

---

## 10. Best Practices

- **Run against MiniStack, not mocks** — E2E tests must hit real HTTP endpoints backed by MiniStack services. Unit-level mocks are the developer's responsibility.
- **Use native `fetch`** — no axios or request library needed. Node.js 25 native fetch is sufficient.
- **Validate with Joi** — always define response schemas and validate the full response shape, not just status codes.
- **Environment variables only** — never hard-code URLs, tokens, or credentials. Read everything from `process.env`.
- **Exit code discipline** — exit `0` on all pass, `1` on any failure. This enables CI and script chaining.
- **Test auth and no-auth paths** — always test both authenticated and unauthenticated access to protected endpoints.
- **Clean test users** — use deterministic test emails and clean up test data when possible.
- **Log clearly** — prefix each assertion with `✅ PASS` or `❌ FAIL` for easy scanning.
