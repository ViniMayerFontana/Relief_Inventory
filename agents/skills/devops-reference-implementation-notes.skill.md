# DevOps CDK Implementation Skill

Step-by-step algorithm for provisioning AWS CDK infrastructure: constructs, Lambda stubs, IAM grants, stack outputs, and QA validation.

> Cross-references: `devops-cdk-nodejs.skill.md` (construct patterns reference) · `cdk.skill.md` (resource naming) · `dev-bestpractices.skill.md` (universal coding standards) · `planck-cdk-package.skill.md` (legacy migration)

---

## 1. When to Use This Skill

- Creating or modifying CDK Constructs or Stacks.
- Provisioning Lambda, DynamoDB, S3, API Gateway, or Cognito resources.
- Wiring IAM grants, `CfnOutput` exposures, and Joi environment validation.
- Creating blank Lambda stubs for developer profiles to implement.
- Running CDK tests or validating infrastructure locally against MiniStack.

---

## 2. Algorithm Steps

Execute in this order for every CDK deliverable:

1. **Create a Dev Plan** — list all files to create or modify before touching any code.
2. **Define test cases first** — write CDK construct test skeletons (TDD) before implementation.
3. **Implement constructs** — follow §5 (Construct Pattern), §7–§9 (explicit CDK patterns), §10 (IAM), §11 (Outputs).
4. **Create Lambda stubs** — follow §6 (Lambda Stub Pattern) for each stub.
5. **Apply naming conventions** — verify every resource follows §4.1 (dual naming: construct logical ID + AWS resource name).
6. **Run QA gate** — execute all tools in §12 with zero critical findings.
7. **Deploy to MiniStack** — follow §16 to validate locally.
8. **Run Delivery Checklist** — every item in §17 must pass before handing off.

---

## 3. Hard Gates

1. Create a Dev Plan before any infrastructure code or test code.
2. Use TDD for construct work: define test cases first, then implement.
3. Run all analysis, edits, builds, synth, tests, and validation inside project containers.
4. Deploy to MiniStack after every significant infrastructure change to validate CDK code locally.

## 4. Core Technical Constraints

1. AWS CDK v2.
2. Node.js 25 with ES Modules (.mjs) (project convention; use Runtime.NODEJS_24_X for Lambda — highest available runtime).
3. Do NOT use `@planck-climate/planck-cdk` package (see [`planck-cdk-package.skill.md`](../skills/planck-cdk-package.skill.md) for migration guide). Write explicit, readable CDK constructs that an AI agent can easily understand and maintain.
4. No Lambda business logic in DevOps tasks. Provision infra and create blank service Lambda stubs only.
5. Every source file must be ≤ 400 lines (excluding blank lines and comments). Split by responsibility if exceeded.
6. Every file must contain inline comments explaining the intent of non-obvious logic and architectural decisions.

## 4.1 Resource Naming Conventions (Mandatory)

This project uses a **dual naming convention** — separate patterns for CDK construct logical IDs and AWS resource names. Both follow a **three-part scope** (`${stage}-${stackName}-${componentName}`).

### Construct Logical ID — `{stage}-{stackName}-{componentName}Component`

The first argument to any CDK construct (the logical ID within the CDK app) must follow:

```
{stage}-{stackName}-{componentName}Component
```

Examples: `dev-archref-restApi`, `dev-archref-imageTable`, `dev-archref-createUserFn`.

### AWS Resource Name — `{stage}-{stackName}-{componentName}-{suffix}`

The human-readable AWS resource name follows:

| Resource | Pattern |
|---|---|
| Lambda | `${stage}-${stackName}-${componentName}-fn` |
| DynamoDB Table | `${stage}-${stackName}-${componentName}-table` |
| S3 Bucket | `${stage}-${stackName}-${componentName}-bucket` |
| REST API | `${stage}-${stackName}-${componentName}-api` |
| Secret | `${stage}-${stackName}-${componentName}-secret` |
| SQS Queue | `${stage}-${stackName}-${componentName}-queue` |

### Example

```js
const stage = process.env.STAGE;
const stackName = 'archref';

new Function(this, `${stage}-${stackName}-createUserFn`, {  // ← logical ID: Component pattern
    functionName: `${stage}-${stackName}-create-user-fn`,    // ← AWS name: three-part
});

new Table(this, `${stage}-${stackName}-usersTable`, {        // ← logical ID: Component pattern
    tableName: `${stage}-${stackName}-users-table`,          // ← AWS name: three-part
});
```

## 5. Construct Pattern (Mandatory)

Every construct should follow this pattern:
1. Extend `Construct`.
2. Validate `env` and `props` at constructor start via `static validate(env, props)`.
3. Use Joi with `abortEarly: false`.
4. Build resources using explicit raw CDK constructs (no `@planck-climate/planck-cdk` — see [`planck-cdk-package.skill.md`](../skills/planck-cdk-package.skill.md) for migration guide).
5. Apply construct logical ID naming: `${stage}-${stackName}-${componentName}Component`.
6. Apply AWS resource naming: `${stage}-${stackName}-${componentName}-${suffix}`.
7. Apply IAM least privilege grants.
8. Expose outputs in `output()` with `CfnOutput`.

Validation baseline:
- `STAGE` must be one of: `local`, `dev`, `test`, `prod`.
- Validate all required env vars and required props.

```js
// exampleConstructor.mjs — CDK construct for the Example feature.
// Provisions: Lambda, DynamoDB table, REST API.
// Naming: ${stage}-example-* pattern.
// Do not add business logic here; Lambda stubs are placeholders for dev-nodejs/dev-go.
import { Construct } from 'constructs';
import { Function, Runtime, Code } from 'aws-cdk-lib/aws-lambda';
import { Table, AttributeType } from 'aws-cdk-lib/aws-dynamodb';
import { CfnOutput } from 'aws-cdk-lib';
import Joi from 'joi';

const envSchema = Joi.object({
    STAGE: Joi.string().valid('local', 'dev', 'test', 'prod').required(),
}).unknown(true);

export default class ExampleConstructor extends Construct {
    constructor(scope, id, env, props) {
        super(scope, id);
        ExampleConstructor.validate(env, props);
        // build resources...
        this.output();
    }

    output() { /* CfnOutputs */ }

    static validate(env, props) {
        const { error } = envSchema.validate(env, { abortEarly: false });
        if (error) throw new Error(`ExampleConstructor: ${error.message}`);
    }
}
```

## 6. Lambda Stub Pattern (Blank Service Placeholder)

DevOps creates blank Lambda stubs so developer agents can implement business logic. A stub must preserve the agreed signature and contain no domain logic.

Node.js blank stub:
```js
// createUser.mjs — BLANK STUB. Implement business logic here (dev-nodejs).
// Contract: POST /users — expects { email, name } — returns { userId }
/* eslint-disable no-console */
export default async (event) => {
    // TODO: implement by dev-nodejs
    console.log('createUser invoked', JSON.stringify(event));
    return { statusCode: 501, body: JSON.stringify({ message: 'Not implemented' }) };
};
```

Go blank stub:
```go
// main.go — BLANK STUB. Implement business logic here (dev-go).
// Contract: GET /items/{id} — returns { id, name }
package main

import (
    "context"
    "github.com/aws/aws-lambda-go/lambda"
)

func handler(ctx context.Context, event interface{}) (interface{}, error) {
    // TODO: implement by dev-go
    return map[string]string{"message": "not implemented"}, nil
}

func main() { lambda.Start(handler) }
```

## 7. Explicit Lambda Construct (No Wrapper)

Do NOT use `@planck-climate/planck-cdk` (see [`planck-cdk-package.skill.md`](../skills/planck-cdk-package.skill.md) for migration guide). Write explicit CDK Lambda constructs:

```js
// lambdaConstruct.mjs — creates a Node.js Lambda with explicit CDK constructs.
// Runtime: NODEJS_24_X. Handler: createUser.default. Asset: bundled zip.
import { Function, Runtime, Code } from 'aws-cdk-lib/aws-lambda';
import { Duration } from 'aws-cdk-lib';
import { join } from 'path';

// Node.js Lambda
new Function(this, `${stage}-createUserLambda`, { // ← Component pattern
    functionName: `${stage}-createUser`,
    runtime: Runtime.NODEJS_24_X,
    handler: 'createUser.default',
    code: Code.fromAsset(join(workdir, 'lambdas/createUser')),
    timeout: Duration.seconds(30),
    environment: { STAGE: stage, USER_POOL_ID: userPoolId }
});

// Go Lambda
new Function(this, `${stage}-processItemLambda`, { // ← Component pattern
    functionName: `${stage}-processItem`,
    runtime: Runtime.PROVIDED_AL2023,
    handler: 'bootstrap',
    code: Code.fromAsset(join(workdir, 'lambdas/processItem')),
    timeout: Duration.seconds(30),
    environment: { STAGE: stage }
});
```

## 8. Explicit Table Construct (No Wrapper)

```js
// tableConstruct.mjs — creates a DynamoDB table with explicit CDK constructs.
import { Table, AttributeType, BillingMode } from 'aws-cdk-lib/aws-dynamodb';
import { RemovalPolicy } from 'aws-cdk-lib';

// Table name: ${stage}-userstable
new Table(this, `${stage}-usersTable`, { // ← Component pattern
    tableName: `${stage}-userstable`,
    partitionKey: { name: 'id', type: AttributeType.STRING },
    billingMode: BillingMode.PAY_PER_REQUEST,
    removalPolicy: RemovalPolicy.DESTROY
});
```

## 9. Explicit REST API Construct (No Wrapper)

```js
// restApiConstruct.mjs — creates a REST API with explicit CDK constructs.
import { RestApi, LambdaIntegration } from 'aws-cdk-lib/aws-apigateway';

// REST API name: ${stage}-myStackrestApi
const api = new RestApi(this, `${stage}-myStackRestApi`, { // ← Component pattern
    restApiName: `${stage}-myStackrestApi`,
});

// POST /users
const users = api.root.addResource('users');
users.addMethod('POST', new LambdaIntegration(createUserFn));
```

## 10. IAM and Security Rules

1. Apply least privilege only.
2. Use explicit IAM grant methods from CDK: `fn.grantInvoke(otherFn)`, `table.grantRead(fn)`, `table.grantReadWriteData(fn)`, `bucket.grantRead(fn)`.
3. Do not add wildcard action/resource policies.
4. Keep auth and CORS aligned with requirements.

## 11. Output Rules

All provisioned resources must be exposed through `output()` with `CfnOutput` where relevant:
1. Resource names.
2. ARNs.
3. URLs and API endpoints.

## 12. QA Tooling (Mandatory)

Every DevOps CDK deliverable must be validated with all of the following.
Run from the `src/` directory inside the container — use `npm run` scripts where available.

| Tool | Purpose | npm Script | Direct Command |
|---|---|---|---|
| `eslint` | CDK-specific linting (includes `eslint-plugin-awscdk`) | `npm run lint` | `eslint --config eslint.config.mjs **/*.{js,cjs,mjs}` |
| `prettier` | Formatting consistency | `npm run format` | `prettier --check .` |
| `Jest` | Unit and construct test execution | `npm run test:coverage` | — |
| `Jest` | Unit tests with verbose output | `npm run test` | — |
| All node QA | Run lint + format + tests | `npm run qa:node` | — |
| `golangci-lint` | Go auto-fix lint issues | `npm run go:lint:fix` | `cd archref-go/lambdas && golangci-lint run --fix ./...` |
| `npm` | Install dev dependencies + audit | `npm run node:build:dev` | `npm i --loglevel verbose && npm audit fix` |
| `npm` | Install prod dependencies + audit | `npm run node:build:prod` | `npm i --omit=dev --loglevel verbose && npm audit fix` |
| `npm` | Clean npm artifacts | `npm run node:clean` | `rm -rf node_modules package-lock.json` |
| `npm audit` | Dependency security scan | `npm audit` | `npm audit` |
| `kguard` | Security SAST scan (secrets, banned files) | `npm run sec:kguard` | `npx kguard scan --fix` |
| `semgrep` | Code pattern & security analysis | `npm run sec:semgrep` | `semgrep --config=p/default --config=p/nodejs --config=p/javascript --config=p/golang --config=p/comment . --json > .qaresult/semgrep-results.json 2>.qaresult/semgrep-stderr.log \|\| true` |
| `cdk-nag` | CDK best practice rules (v3+ Validations API) | `npm run cdk:run:stack` | Applied in `main.mjs` via `Validations.of(app).addPlugins(new AwsSolutionsChecks(app, { verbose: true }))` |

## 13. File Naming and Placement

1. Use camelCase for .mjs filenames.
2. Use PascalCase for class names only.
3. Construct file: `src/{stackname}/{stackname}Constructor.mjs`
4. Stack file: `src/{stackname}/{stack}Stack.mjs`
5. Test file: `src/{stackname}/{stackname}Constructor.test.mjs`
6. Export new stacks from `src/stacks.mjs`.
7. Register new stacks in `src/main.mjs`.

## 14. Linting and Code Quality

3. ESLint uses flat config (`eslint.config.mjs`) — no `.eslintrc` file.
2. Add inline directives where needed (for example `no-new` and `import/no-relative-packages` in construct/stack files).
3. Keep errors descriptive and actionable.
4. Enforce max 400 lines per file via `eslint max-lines` rule (skip blank lines and comments).

## 15. Testing Requirements

1. Use `@aws-cdk/assertions` with `Template.fromStack()`.
2. Validate resource creation and key properties.
3. Validate IAM grants are present.
4. Validate `CfnOutputs` exist.
5. Add validation-failure test cases for required env vars and props.
6. Unit tests AND integration tests are required before any infrastructure code.

## 16. Local Execution and Deploy

When local deployment is required:
1. Deploy from src:
   - `cd src && npx cdk deploy --all --require-approval never`
2. Validate deployed resources by querying MiniStack endpoints.

MiniStack endpoints:
1. Inside Docker: `http://localhost.ministack.cloud:4566`
2. Host machine: `http://localhost:4566`

## 17. Delivery Checklist

Before completion, confirm:
1. Dev Plan was created first.
2. Resource naming follows the `${stage}-${name}${suffix}` pattern for every resource type.
3. Explicit CDK constructs used — no `@planck-climate/planck-cdk` (see [`planck-cdk-package.skill.md`](../skills/planck-cdk-package.skill.md) for migration guide).
4. Blank Lambda stubs created with documented signature contracts.
5. Validation and least-privilege IAM are implemented.
6. `output()` includes required CfnOutputs.
7. Stack export/registration updates are complete.
8. All QA tools run with no critical findings (eslint-plugin-awscdk, cdk-nag, Jest, kguard, semgrep).
9. Tests were added or updated and pass.
10. Deployed to MiniStack and validated.
11. README for delivered infrastructure work was created or updated.
12. No source file exceeds 400 lines.
13. All files contain inline comments explaining intent for future AI agents.
