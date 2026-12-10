# MiniStack Deploy Skill

Quick reference for deploying to and testing against **MiniStack** — the lightweight AWS service emulator used by this project.

> **This project does NOT use LocalStack.** MiniStack (`ministackorg/ministack:latest`) replaces LocalStack as the local AWS emulator. All references to `localhost.localstack.cloud` or LocalStack-specific configurations do not apply.

MiniStack is pre-configured in `docker-compose.yml` and runs as the `ministack` container. It is already connected to the `paperclipai` container via the shared `ministack-network`.

> **⚠️ Agent Scope Note:** The AI agent runs **inside** the `paperclipai` container and can interact with MiniStack services (AWS API calls, CDK deployments, etc.) via `ministack:4566`. However, the agent **cannot** manage the MiniStack container lifecycle — commands like `docker compose`, `npm run ministack:*`, and `npm run services:*` are **host-level operations** that must be executed by a human on the host machine. Sections below use the following labels:
> - **🧑‍💻 Host** — command must be run on the host machine (not available to the agent).
> - **🤖 Agent** — command can be run by the agent from inside `paperclipai`.

---

## 1. Architecture & Connectivity

```
┌──────────────────────────────────────────┐
│  paperclipai container                    │
│                                          │
│  awslocal → http://ministack:4566        │
│  cdklocal → http://ministack:4566        │
│  AWS SDK  → http://ministack:4566        │
│                                          │
│  DNS aliases (via ministack-network):    │
│  - localhost.ministack.cloud :4566       │
│  - s3.localhost.ministack.cloud :4566    │
└──────────────────┬───────────────────────┘
                   │ ministack-network
┌──────────────────▼───────────────────────┐
│  ministack container                     │
│  (ministackorg/ministack:latest)         │
│  Port: 4566                              │
│  Services: s3, lambda, sqs, dynamodb,    │
│            iam, sts, cloudformation,      │
│            ecr, apigateway, ssm, logs,    │
│            events, sns, secretsmanager,   │
│            stepfunctions, kms, cognito,   │
│            cloudwatch, cloudtrail,        │
│            elasticache, redshift, rds,    │
│            route53, eks, elb, autoscaling │
└──────────────────────────────────────────┘
```

### Endpoint Aliases

| Alias | Usage | Scope |
|-------|-------|-------|
| `http://ministack:4566` | All AWS services — use **inside** `paperclipai` container | Docker internal |
| `http://localhost.ministack.cloud:4566` | General AWS endpoint — use from **host** machine | Host |
| `http://s3.localhost.ministack.cloud:4566` | S3 path-style requests — use from **host** | Host |

> **From `paperclipai` container:** always use `ministack:4566` — the container name resolves via Docker DNS on `ministack-network`.
>
> **From host:** use the `*.localhost.ministack.cloud:4566` aliases.

---

## 2. Prerequisites

MiniStack must be running before any deployment or test commands:

Verify MiniStack is healthy:

| Scope | Command |
|-------|---------|
| **🧑‍💻 Host** | `curl -f http://localhost.ministack.cloud:4566/health` |
| **🤖 Agent** (inside paperclipai) | `curl -f http://ministack:4566/health` |

---

## 3. Environment Variables

When working inside `paperclipai`, the AWS SDK and CLI are pre-configured via `env/paperclipai.env` and `env/docker.env`.

### For CDK Deployments (inside paperclipai as root)

```env
AWS_ENDPOINT_URL=http://ministack:4566
AWS_ACCESS_KEY_ID=test
AWS_SECRET_ACCESS_KEY=test
AWS_DEFAULT_REGION=us-east-1
STAGE=local
```

For S3 clients that require path-style addressing:

```env
S3_FORCE_PATH_STYLE=true
```

### For Application Code (Lambda functions)

```env
MINISTACK_HOST=ministack
MINISTACK_PORT=4566
AWS_ACCESS_KEY_ID=test
AWS_SECRET_ACCESS_KEY=test
AWS_DEFAULT_REGION=us-east-1
```

> **Important:** `aws env/docker.env` already contains `MINISTACK_HOST=ministack` and `MINISTACK_PORT=4566`. You do NOT need to set up real AWS credentials for local development — MiniStack accepts any credentials.

---

## 4. CDK Deployment to MiniStack

All CDK commands run **inside the `paperclipai` container as paperclipai**.


### 4.1 Verify Connectivity

```bash
awslocal sts get-caller-identity
```

Expected output:
```json
{
    "UserId": "AKIA-EXAMPLE-FAKE-KEY-ID",
    "Account": "000000000000",
    "Arn": "arn:aws:iam::000000000000:root"
}
```

### 4.2 Bootstrap CDK

Before first deployment, bootstrap the CDK toolchain:

```bash
cdklocal bootstrap
```

This creates the CDK asset bucket (`cdk-hnb659fds-assets-000000000000-us-east-1`) in MiniStack.

### 4.3 Deploy Stacks

```bash
# Deploy a specific stack
cdklocal deploy <StackName> --require-approval never

# Deploy all stacks
cdklocal deploy --all --require-approval never
```

### 4.4 Destroy Stacks

```bash
cdklocal destroy <StackName>
cdklocal destroy --all
```

> **Do NOT run `cdk deploy` or `cdk destroy`** against MiniStack — use the `awslocal` and `cdklocal` wrappers that automatically point to the MiniStack endpoint.

---

## 5. Testing Against MiniStack

### 5.1 AWS CLI Verification

**🤖 Agent** — from inside `paperclipai` (as root):

```bash
# List Lambda functions
awslocal lambda list-functions

# List DynamoDB tables
awslocal dynamodb list-tables

# List S3 buckets
awslocal s3 ls

# List SQS queues
awslocal sqs list-queues

# List API Gateway APIs
awslocal apigateway get-rest-apis

# Invoke a Lambda directly
awslocal lambda invoke \
    --function-name local-myFunction \
    --payload '{"body":"{\"email\":\"test@test.com\"}"}' \
    output.json && cat output.json

# Put an item in DynamoDB
awslocal dynamodb put-item \
    --table-name my-table \
    --item '{"pk": {"S": "test"}, "data": {"S": "hello"}}'

# Send an SQS message
awslocal sqs send-message \
    --queue-url http://ministack:4566/000000000000/my-queue \
    --message-body '{"test": true}'
```

### 5.2 HTTP / Curl Verification

**🤖 Agent** — from inside `paperclipai`:

```bash
# Health check
curl -f http://ministack:4566/health

# API Gateway — invoke a deployed endpoint
curl -f http://ministack:4566/restapis/<api-id>/local/_user_request_/users
```

**🧑‍💻 Host:**

```bash
curl -f http://localhost.ministack.cloud:4566/health
```

### 5.3 Node.js SDK — Connecting to MiniStack

When writing Lambda code or tests that run inside `paperclipai`, configure the AWS SDK client:

```js
// Only override endpoint in non-production environments
const isLocal = process.env.STAGE === 'local';
const ministackHost = process.env.MINISTACK_HOST || 'ministack';
const ministackPort = process.env.MINISTACK_PORT || '4566';
const endpoint = `http://${ministackHost}:${ministackPort}`;

import { DynamoDBClient } from '@aws-sdk/client-dynamodb';

const client = new DynamoDBClient({
    ...(isLocal && { endpoint }),
    region: process.env.AWS_DEFAULT_REGION || 'us-east-1',
    credentials: isLocal
        ? { accessKeyId: 'test', secretAccessKey: 'test' }
        : undefined,
});
```

For S3 with path-style forcing:

```js
import { S3Client } from '@aws-sdk/client-s3';

const s3 = new S3Client({
    ...(isLocal && {
        endpoint,
        forcePathStyle: true,
    }),
    region: process.env.AWS_DEFAULT_REGION || 'us-east-1',
    credentials: isLocal
        ? { accessKeyId: 'test', secretAccessKey: 'test' }
        : undefined,
});
```

---

## 6. Application Code Pattern

When writing Lambda handlers that run both locally (MiniStack) and in production (AWS), use the `STAGE` environment variable to switch endpoints:

```js
const isLocal = process.env.STAGE === 'local';

const dynamoConfig = isLocal
    ? {
          endpoint: `http://${process.env.MINISTACK_HOST || 'ministack'}:${process.env.MINISTACK_PORT || '4566'}`,
          region: 'us-east-1',
          credentials: { accessKeyId: 'test', secretAccessKey: 'test' },
      }
    : {
          region: process.env.AWS_DEFAULT_REGION,
      };

const client = new DynamoDBClient(dynamoConfig);
```

This pattern ensures:
- Code is **portable** between MiniStack and real AWS
- No hardcoded endpoints in production
- Lambda environment variables switch behavior cleanly

---

---

## 7. Mock Services for External APIs

When a Lambda calls an external HTTP API (Deepseek, OpenAI, etc.), the local environment must replace it with a mock server. The mock runs as a Node.js process inside the `paperclipai` container.

### 7.1 Architecture with Mock Service

```mermaid
flowchart LR
    Agent[Agent / Tester] --> MiniGW[MiniStack API Gateway<br/>ministack:4566]
    MiniGW --> Lambda[Lambda]
    Lambda --> MiniStack[MiniStack<br/>DynamoDB, Cognito, S3, …]
    Lambda --> Mock[Mock Server<br/>localhost:&lt;port&gt;]
```

- **MiniStack** emulates AWS services (DynamoDB, Cognito, API Gateway, etc.).
- **Mock server** emulates external HTTP APIs that the Lambda depends on.
- The Lambda uses the same code — environment variables switch the target URL.

### 7.2 Mock Server Lifecycle

| Step | Scope | Action |
|------|-------|--------|
| Start mock | **🤖 Agent** | `node mock-server.mjs &` (background process) |
| Verify mock | **🤖 Agent** | `curl -f http://localhost:<port>/health` |
| Deploy stack | **🤖 Agent** | `cdklocal deploy --all --require-approval never` |
| Set env vars | **🤖 Agent** | `awslocal lambda update-function-configuration ...` |
| Stop mock | **🤖 Agent** | `kill $MOCK_PID` |

### 7.3 Environment Variable Routing

The Lambda reads the external API URL from an env var (e.g. `DEEPSEEK_API_URL`). Locally, this points to the mock:

```env
# Local (MiniStack) — mock inside paperclipai container
DEEPSEEK_API_URL=http://localhost:3099

# Production — real API
# DEEPSEEK_API_URL=https://api.deepseek.com/v1
```

### 7.4 Related Skill

For full instructions on creating and running mock servers for E2E tests, see [`tests-e2e-ministack.skill.md`](../skills/tests-e2e-ministack.skill.md) section **7. External API Mock Servers**.

---

## 8. awslocal / cdklocal Wrappers

The `paperclipai` container includes `awslocal` and `cdklocal` wrappers (provided by the `awscli-local` and `cdk-local` pip packages or equivalent).

These wrappers:
- Automatically read `AWS_ENDPOINT_URL` from the environment
- Translate standard AWS CLI and CDK commands to target MiniStack
- Accept the same arguments as their `aws` / `cdk` counterparts

```bash
# These are equivalent inside paperclipai:
awslocal sts get-caller-identity
# → runs: aws --endpoint-url=http://ministack:4566 sts get-caller-identity

cdklocal deploy --all --require-approval never
# → runs: cdk --app cdk.out deploy --all --require-approval never
#   (with endpoint pointing to ministack)
```

> If `awslocal` or `cdklocal` are unavailable, use the explicit `--endpoint-url` flag:
> ```bash
> aws --endpoint-url=http://ministack:4566 sts get-caller-identity
> ```

---

## 9. Services Enabled

MiniStack is configured (via `env/ministack.env`) with the following services:

```
s3, lambda, sqs, dynamodb, iam, sts, cloudformation, ecr,
apigateway, ssm, logs, events, sns, secretsmanager,
stepfunctions, kms, cognito, cloudwatch, cloudtrail,
elasticache, redshift, rds, route53, elasticbeanstalk,
eks, elasticloadbalancing, autoscaling
```

If a service you need is not listed, add it to the `SERVICES` variable in `env/ministack.env` and restart the container:


---

## 10. Data Persistence

MiniStack persists data to the `ministack-data` Docker volume (`/var/lib/ministack` inside the container).

- Data survives container restarts


---

## 11. Common Mistakes

| ❌ Mistake | ✅ Fix |
|-----------|--------|
| Using `localhost:4566` inside `paperclipai` | Use `ministack:4566` — the container name resolves via Docker DNS |
| Running `cdk deploy` instead of `cdklocal deploy` | Always use `cdklocal` to target MiniStack |
| Forgetting to bootstrap before first deploy | Run `cdklocal bootstrap` before `cdklocal deploy` |
| Using real AWS credentials in local env | MiniStack accepts `test`/`test` — never use real keys locally |
| Setting `AWS_ENDPOINT_URL` in production code | Use `STAGE === 'local'` guard — never hardcode endpoints in production paths |
| Expecting LocalStack-specific features | MiniStack is NOT LocalStack — it has different service implementations and limitations |

---

## 12. See Also

- `env/ministack.env` — MiniStack service configuration (enabled services, persistence)
- `README.md` — Full project quick start and architecture
- `scripts/` — Build and deployment utilities
- `wiki/agents/skills/cdk.skill.md` — CDK resource naming and project conventions
- `wiki/agents/skills/nodejs.skill.md` — Node.js runtime and module system conventions
