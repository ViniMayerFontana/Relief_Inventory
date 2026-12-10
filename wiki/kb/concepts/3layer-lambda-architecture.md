# 3-Layer Lambda Architecture

**Status:** stable  
**Applies to:** all Go and NodeJS Lambda functions in this project  
**Enforced by:** `dev-bestpractices.skill.md`, all dev agent profiles

---

## Overview

Every Lambda function in this project is organized into exactly three layers. The handler entry point (`main.go` / `handler.mjs`) is NOT a layer — it only bootstraps the invocation and delegates immediately to the builder.

```
┌─────────────────────────────────────────────────────────┐
│  Lambda Handler  (main.go / handler.mjs)                │
│  Entry point only. Parses event, calls builder, returns │
│  the response. Contains zero business logic.            │
└────────────────────────┬────────────────────────────────┘
                         │ calls
                         ▼
┌─────────────────────────────────────────────────────────┐
│  Builder Layer  (*_builder.go / *Builder.mjs)           │
│  Orchestration. Calls service for logic, calls adapter  │
│  for I/O. Owns the request/response transformation.     │
└───────────┬─────────────────────┬───────────────────────┘
            │ calls               │ calls
            ▼                     ▼
┌───────────────────┐   ┌─────────────────────────────────┐
│  Service Layer    │   │  Adapter Layer                  │
│  (*_service.go /  │   │  (*_adapter.go / *Adapter.mjs)  │
│   *Service.mjs)   │   │                                 │
│  Pure business    │   │  All external I/O: DynamoDB, S3, │
│  logic. No I/O.   │   │  SQS, Cognito, HTTP, etc.       │
│  No AWS SDK.      │   │  Returns domain objects, never  │
│  Fully testable   │   │  raw AWS SDK responses.         │
│  without mocks.   │   │                                 │
└───────────────────┘   └─────────────────────────────────┘
```

---

## Layer Responsibilities

### Handler (`main.go` / `handler.mjs`)
- Parse the raw Lambda event (API Gateway proxy, SQS event, S3 notification, etc.).
- Validate the event shape (not business rules — that belongs in service).
- Call the **builder** with a clean domain input struct/object.
- Return the formatted response (HTTP status code + body).
- **Must not** contain business logic, AWS SDK calls, or data transformation.

### Builder (`*_builder.go` / `*Builder.mjs`)
- Coordinate the interaction between the service and the adapter.
- Fetch data needed by the service (via adapter), run the service, persist results (via adapter).
- Own the mapping between domain objects and API responses.
- **Must not** contain raw SQL / DynamoDB expressions — delegate to the adapter.
- **Must not** contain business invariants — delegate to the service.

### Service (`*_service.go` / `*Service.mjs`)
- Contain all business rules and invariants.
- Accept plain data structures — no I/O interfaces, no AWS types.
- Fully deterministic and pure: same inputs always produce same outputs.
- **Must not** import AWS SDK packages.
- **Must not** log or perform I/O of any kind.

### Adapter (`*_adapter.go` / `*Adapter.mjs`)
- Wrap all external services: DynamoDB, S3, SQS, Cognito, HTTP APIs, SSM, etc.
- Accept and return **domain objects** — never expose raw AWS SDK types to the builder.
- Handle AWS SDK retries, error translation, and marshalling.
- **Must not** contain business logic.
- Define an interface (Go) or export a factory function (NodeJS) so the builder can be tested with a mock.

---

## Folder Structure

Lambda folders use **camelCase** names. Each layer lives in its own subdirectory. Tests live alongside source files inside each layer folder. A `shared/` directory at the `lambdas/` root holds utilities used across Lambdas.

### Primary structure — layers as subdirectories

**Go:**
```
src/archref-go/lambdas/
├── createUserGo/                          # camelCase Lambda name
│   ├── main.go                            # Handler entry point
│   ├── main_test.go
│   ├── service/
│   │   ├── create_user_service.go
│   │   └── create_user_service_test.go
│   ├── builder/
│   │   ├── create_user_builder.go
│   │   └── create_user_builder_test.go
│   └── adapter/
│       ├── create_user_adapter.go
│       └── create_user_adapter_test.go
└── shared/                                # Shared types/utilities across Lambdas
```

**NodeJS:**
```
src/archref/lambdas/
├── createUser/                            # camelCase Lambda name
│   ├── createUser.mjs                     # Handler entry point
│   ├── createUser.test.mjs
│   ├── createUserValidator.mjs            # Joi schemas
│   ├── service/
│   │   ├── createUserService.mjs
│   │   └── createUserService.test.mjs
│   ├── builder/
│   │   ├── createUserBuilder.mjs
│   │   └── createUserBuilder.test.mjs
│   └── adapter/
│       ├── createUserAdapter.mjs
│       └── createUserAdapter.test.mjs
└── shared/                                # Shared utilities across Lambdas
```

### Alternative structure — service at handler level

Accepted when the handler itself acts as the service/gateway entry point:

```
src/archref/lambdas/
├── createUser/
│   ├── createUser.mjs                     # Handler + service logic
│   ├── createUser.test.mjs
│   ├── createUserValidator.mjs
│   ├── builder/
│   │   └── createUserBuilder.mjs
│   └── adapter/
│       └── createUserAdapter.mjs
├── shared/
└── # other Lambda folders
```

---

## What Belongs Where

### Handler — belongs
- ✅ Parsing `event.body` and `event.pathParameters`
- ✅ Calling the builder with a typed domain input
- ✅ Returning `{ statusCode, headers, body }`
- ✅ Top-level try/catch for unhandled errors

### Handler — does NOT belong
- ❌ Any DynamoDB or S3 call
- ❌ Business rules ("a user can only belong to one group")
- ❌ Data transformation beyond parsing the raw event

### Builder — belongs
- ✅ `const user = await adapter.getUser(userId)` — fetch via adapter
- ✅ `const result = service.applyBusinessRule(user, input)` — run via service
- ✅ `await adapter.saveResult(result)` — persist via adapter
- ✅ Mapping domain objects to HTTP response shape

### Builder — does NOT belong
- ❌ `if (user.role !== 'admin') throw new Error(...)` — put in service
- ❌ `docClient.send(new GetCommand(...))` — put in adapter
- ❌ Retry logic for AWS calls — put in adapter

### Service — belongs
- ✅ Validation of business invariants
- ✅ Calculation, transformation, and aggregation of domain data
- ✅ Throwing domain-specific errors (`UserNotFoundError`, `ConflictError`)

### Service — does NOT belong
- ❌ `import { DynamoDBClient } from '@aws-sdk/client-dynamodb'`
- ❌ `fetch('https://external-api.com/...')`
- ❌ `console.log(...)` or any side effects

### Adapter — belongs
- ✅ `new GetCommand({ TableName: process.env.TABLE_NAME, Key: { id } })`
- ✅ Translating `ConditionalCheckFailedException` to a domain `ConflictError`
- ✅ Marshalling DynamoDB items to/from domain objects

### Adapter — does NOT belong
- ❌ `if (user.age < 18) throw new Error(...)` — put in service
- ❌ Orchestrating multiple adapter calls — put in builder
- ❌ Constructing the final HTTP response

---

## Go Implementation Example

```go
// create_user_adapter.go — Adapter layer.
// Wraps DynamoDB PutItem. Returns domain User, never raw SDK types.
// Translates ConditionalCheckFailedException to domain ConflictError.

type UserStore interface {
    SaveUser(ctx context.Context, user User) error
}

type dynamoAdapter struct {
    client *dynamodb.Client
    table  string
}

func (a *dynamoAdapter) SaveUser(ctx context.Context, user User) error {
    item, err := attributevalue.MarshalMap(user)
    if err != nil {
        return fmt.Errorf("marshal user: %w", err)
    }
    _, err = a.client.PutItem(ctx, &dynamodb.PutItemInput{
        TableName: &a.table,
        Item:      item,
    })
    if err != nil {
        return fmt.Errorf("PutItem: %w", err)
    }
    return nil
}
```

```go
// create_user_service.go — Service layer.
// Pure business logic: validates uniqueness constraint and builds domain User.
// No I/O, no AWS SDK imports.

func NewUser(email, name string) (User, error) {
    if email == "" {
        return User{}, errors.New("email is required")
    }
    return User{
        ID:        uuid.New().String(),
        Email:     email,
        Name:      name,
        CreatedAt: time.Now().UTC(),
    }, nil
}
```

```go
// create_user_builder.go — Builder layer.
// Orchestrates: validate → create domain object → persist via adapter.
// Owns translation of domain objects to response DTOs.

func (b *Builder) CreateUser(ctx context.Context, email, name string) (UserResponse, error) {
    user, err := service.NewUser(email, name)
    if err != nil {
        return UserResponse{}, err
    }
    if err := b.store.SaveUser(ctx, user); err != nil {
        return UserResponse{}, fmt.Errorf("save user: %w", err)
    }
    return UserResponse{ID: user.ID, Email: user.Email}, nil
}
```

---

## NodeJS Implementation Example

```js
// createUserAdapter.mjs — Adapter layer.
// Wraps DynamoDB PutItem. Returns domain User object, not raw AWS response.
// Translates ConditionalCheckFailedException to domain ConflictError.

import { DynamoDBClient, PutItemCommand } from '@aws-sdk/client-dynamodb';
import { marshall } from '@aws-sdk/util-dynamodb';

const client = new DynamoDBClient({});

export const saveUser = async (user) => {
    await client.send(new PutItemCommand({
        TableName: process.env.USERS_TABLE,
        Item: marshall(user),
        ConditionExpression: 'attribute_not_exists(id)',
    }));
    return user;
};
```

```js
// createUserService.mjs — Service layer.
// Pure business logic: constructs a validated domain User.
// No imports from AWS SDK. No I/O. Fully testable without mocks.

import { v4 as uuidv4 } from 'uuid';

export const createUser = (email, name) => {
    if (!email) throw new Error('email is required');
    return {
        id: uuidv4(),
        email,
        name,
        createdAt: new Date().toISOString(),
    };
};
```

```js
// createUserBuilder.mjs — Builder layer.
// Orchestrates: validate → service → adapter.
// Owns request/response transformation for the handler.

import { createUser } from './createUserService.mjs';
import { saveUser } from './createUserAdapter.mjs';

export const build = async ({ email, name }) => {
    const user = createUser(email, name);
    await saveUser(user);
    return { id: user.id, email: user.email };
};
```

```js
// createUser.mjs — Handler entry point.
// Parses event, validates input with Joi, delegates to builder, returns HTTP response.
// Contains zero business logic. Never trust the frontend — validate all inputs here.
/* eslint-disable no-console */

import schema from './createUserValidator.mjs';
import { build } from './builder/createUserBuilder.mjs';

const headers = { 'Content-Type': 'application/json' };

export default async (event) => {
    const body = JSON.parse(event.body || '{}');
    const { error, value } = schema.validate(body, { abortEarly: false, stripUnknown: true });
    if (error) {
        return { statusCode: 400, headers, body: JSON.stringify({ errors: error.details.map(d => d.message) }) };
    }
    try {
        const result = await build(value);
        return { statusCode: 201, headers, body: JSON.stringify(result) };
    } catch (err) {
        console.error('createUser error', err);
        return { statusCode: 500, headers, body: JSON.stringify({ error: err.message }) };
    }
};
```

```js
// createUserValidator.mjs — Joi validation schema.
// All request fields validated here at the handler boundary. Never trust frontend input.
// Use env vars for resource references — never hardcode names.

import Joi from 'joi';

export default Joi.object({
    email: Joi.string().email().required(),
    name: Joi.string().min(1).max(100).required(),
});
```

---

## Data Flow

```
API Gateway Event
      │
      ▼
  Handler ──── parses event body ────► { email, name }
      │
      │ calls build({ email, name })
      ▼
  Builder ──── calls service ─────► createUser(email, name) → User domain object
      │                                  (pure, no I/O)
      │ calls adapter
      ▼
  Adapter ──── DynamoDB PutItem ──► saves User to table
      │
      ▼
  Builder ──── maps User → { id, email } ──► returns to Handler
      │
      ▼
  Handler ──── returns { statusCode: 201, body: { id, email } }
```

---

## Testing Strategy Per Layer

| Layer | Test type | Mocks needed |
|-------|-----------|--------------|
| Handler | Unit | Mock builder |
| Builder | Unit | Mock adapter interface / module |
| Service | Unit | **None** — pure functions |
| Adapter | Integration | MiniStack or AWS SDK test doubles |

See `skill-tests-lambda-go.skill.md` and `skill-tests-lambda-nodejs.skill.md` for full testing patterns.

---

## Key Rules (enforced by all dev profiles)

1. The handler may only call the **builder**. Never call service or adapter directly from the handler.
2. The builder may call **both** service and adapter, but never raw AWS SDK directly.
3. The service must have **zero imports** from AWS SDK packages.
4. The adapter defines an **interface** (Go) or is **injected** (NodeJS) so it can be replaced with a mock in tests.
5. Every layer file must have a header comment stating its layer and responsibility.
6. No layer file exceeds **400 lines**.

---

## See Also

- `wiki/agents/skills/dev-bestpractices.skill.md` — Guard clauses, naming, file length limits
- `wiki/agents/skills/skill-lambda-go.skill.md` — Full Go Lambda development guide (FT-012)
- `wiki/agents/skills/skill-lambda-nodejs.skill.md` — Full NodeJS Lambda development guide (FT-013)
- `wiki/agents/skills/skill-tests-lambda-go.skill.md` — Testing guide for Go layers (FT-016)
- `wiki/agents/skills/skill-tests-lambda-nodejs.skill.md` — Testing guide for NodeJS layers (FT-017)
