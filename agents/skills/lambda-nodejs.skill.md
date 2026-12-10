# AWS Lambda Development in NodeJS Skill

Gives the `dev-nodejs` agent complete instructions for implementing AWS Lambda functions in NodeJS (ES Modules `.mjs`) in this project: file structure, handler patterns, Joi validation, CDK integration, and QA gates.

> Cross-references: `dev-bestpractices.skill.md`

---

## 1. When to Use This Skill

- Implementing any new NodeJS Lambda function.
- Modifying or extending an existing NodeJS Lambda.
- Adding Joi validation or environment variable checks.

---

## 2. Mandatory Folder Structure

Lambda folder names use **camelCase**. Tests live alongside the source files they test.

```
src/archref/lambdas/
├── createUser/                            # camelCase Lambda name
│   ├── createUser.mjs                     # Handler entry point (exports default async function)
│   ├── createUser.test.mjs
│   └── createUserValidator.mjs            # Joi schemas — required for all Lambdas with a request body
└── shared/                                # Shared utilities across Lambdas
```

Each file must open with an inline header comment (see `dev-bestpractices.skill.md` §4).

---

## 3. Standard Handler Pattern

```js
/* eslint-disable no-console */
// createUser.mjs — Handler entry point.
// Validates input with Joi, then processes the request.
// Never trust the frontend — validate all inputs with Joi before processing.

import schema from './createUserValidator.mjs';

const headers = {
    'Content-Type': 'application/json',
    'Access-Control-Allow-Origin': '*',
};

export default async (event) => {
    try {
        const { error, value } = schema.validate(JSON.parse(event.body), { abortEarly: false, stripUnknown: true });
        if (error) {
            return {
                statusCode: 400,
                headers,
                body: JSON.stringify({ message: 'Validation error', details: error.details.map(d => d.message) }),
            };
        }
        const result = await processRequest(value);
        return { statusCode: 201, headers, body: JSON.stringify(result) };
    } catch (err) {
        console.error(JSON.stringify({ event: 'createUser', error: err.message }));
        return { statusCode: 500, headers, body: JSON.stringify({ error: err.message }) };
    }
};
```

**Rules:**
- `/* eslint-disable no-console */` must be the **first line** of every handler file.
- Export a single `default` async function.
- Validate with Joi before any processing — never trust the frontend.
- Keep request logic in the handler file or in `shared/` utilities — focused and testable.

---

## 4. Standard Response Format

```js
// 200 OK
{ statusCode: 200, headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(data) }

// 201 Created
{ statusCode: 201, headers, body: JSON.stringify({ message: '...', id: '...' }) }

// 400 Bad Request
{ statusCode: 400, headers, body: JSON.stringify({ message: 'Validation error', details: [...] }) }

// 500 Internal Server Error
{ statusCode: 500, headers, body: JSON.stringify({ error: err.message }) }
```

---

## 5. Joi Validation Pattern

```js
// createUserValidator.mjs — Joi schemas for createUser handler.
import Joi from 'joi';

export default Joi.object({
    email: Joi.string().email().required(),
    name:  Joi.string().min(1).max(100).required(),
    group: Joi.string().valid('Admins', 'Doctors').optional(),
});
```

Validate environment variables at module load time:

```js
// createUser.mjs — Validate required env vars at module load time.
import Joi from 'joi';

const envSchema = Joi.object({
    USER_POOL_ID: Joi.string().required(),
}).unknown(true);

const { error } = envSchema.validate(process.env);
if (error) throw new Error(`Missing env vars: ${error.message}`);
```

Rules:
- Always `abortEarly: false` (report all errors at once).
- Always `stripUnknown: true` on request body schemas.
- Define schemas at module level — never inside a request handler.

---

## 6. Commons Lambda Layer

Pre-installed packages available without bundling:
- `joi`, `uuid`, `csv-parse`, `bcryptjs`
- `@aws-sdk/client-dynamodb`, `@aws-sdk/lib-dynamodb`, `@aws-sdk/client-s3`
- `@aws-sdk/client-cognito-identity-provider`, `@aws-sdk/client-sqs`

Import them directly in your Lambda files — they are provided by the layer at runtime.

---

## 7. Environment Variable Access

```js
// ✅ accessed at module top, validated with Joi
const TABLE_NAME = process.env.TABLE_NAME;

// ❌ never deep inside business logic
const doSomething = () => {
    const table = process.env.TABLE_NAME; // wrong — not validated at startup
};
```

---

## 8. CDK Provisioning Pattern

NodeJS Lambdas are provisioned with explicit raw CDK v2 constructs (see [`planck-cdk-package.skill.md`](../skills/planck-cdk-package.skill.md) for legacy migration guide):

```js
import { Function, Code, Runtime } from 'aws-cdk-lib/aws-lambda';
import { join } from 'path';

const stage = process.env.STAGE;

this.createUserLambda = new Function(this, `${stage}-createUser`, {
    functionName: `${stage}-createUser`,
    runtime: Runtime.NODEJS_24_X, // Highest available Lambda runtime (Node.js 25 not available)
    handler: 'createUser.default',
    code: Code.fromAsset(join(__dirname, '../lambdas/createUser')),
    environment: {
        USER_POOL_ID: this.userPool.userPoolId,
    },
});
```

The handler is set to `{name}.default`. Environment variables are passed via the `environment` property.

---

## 9. QA Gate — Run Before Every Delivery

All checks must pass from inside the `archref` container:

```bash
cd src
npm run lint         # ESLint
npm run format       # Prettier check
npm run test:coverage # Jest with coverage
# or all at once:
npm run qa:node
```

---

## 10. Rules / Checklist

- [ ] Lambda folder name is **camelCase** (e.g., `createUser/`, not `create-user/`).
- [ ] Folder structure matches §2: handler and validator at Lambda root, shared utilities in `shared/`.
- [ ] Handler has `/* eslint-disable no-console */` as first line.
- [ ] Handler exports a single `default` async function.
- [ ] All request inputs validated with Joi in the handler before any processing. Never trust the frontend.
- [ ] Joi schemas use `abortEarly: false` and `stripUnknown: true`.
- [ ] All resource names (table, pool, bucket) accessed via `process.env.VAR` — never hardcoded.
- [ ] Env vars validated with Joi at module load time; fail fast if invalid.
- [ ] Standard response format used (statusCode + headers + body).
- [ ] CDK uses `zip: true` and lists all files in `code` array.
- [ ] `npm run qa:node` passes (lint + format + coverage).
- [ ] Every file has inline header comment (§4 of `dev-bestpractices.skill.md`).
