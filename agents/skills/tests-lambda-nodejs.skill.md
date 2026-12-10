# Tests for Lambda NodeJS Skill

Gives the `dev-nodejs` agent complete instructions for writing unit tests and integration tests for NodeJS Lambda functions using Jest in this project: file layout, test strategy, mocking patterns, coverage, and registration.

> Cross-references: `lambda-nodejs.skill.md` · `dev-bestpractices.skill.md`

---

## 1. When to Use This Skill

- Writing unit tests for a new or existing NodeJS Lambda.
- Adding mocks for AWS SDK clients in tests.
- Registering a new Lambda test suite in Jest.

---

## 2. Unit vs. Integration Tests

| Type | Description | AWS Required |
|---|---|---|
| Unit | All AWS calls mocked. No real I/O. | No |
| Integration | Calls real MiniStack endpoints. Run separately. | MiniStack |

This skill focuses on unit tests. For integration test setup, see `ministack-deploy.skill.md`.

---

## 3. Test File Layout

Tests live alongside the source they test. Lambda folder names use camelCase.

```
src/archref/lambdas/createUser/           # camelCase Lambda name
├── createUser.mjs                         # Handler entry point
├── createUserValidator.mjs                # Joi schemas
└── createUser.test.mjs                    # Unit tests (Jest + aws-sdk-client-mock)
```

---

## 4. Jest ES Module Mock Pattern

Use `jest.unstable_mockModule` for `.mjs` files. Import mocked modules **after** calling `jest.unstable_mockModule`:

```js
// createUser.test.mjs
import { jest } from '@jest/globals';

jest.unstable_mockModule('./createUserValidator.mjs', () => ({
    default: { validate: jest.fn() },
}));

// Dynamic import AFTER mock setup
const { default: handler } = await import('./createUser.mjs');
const { default: schema } = await import('./createUserValidator.mjs');
```

For AWS SDK clients, use `aws-sdk-client-mock`:
```js
import { mockClient } from 'aws-sdk-client-mock';
import {
    CognitoIdentityProviderClient,
    AdminCreateUserCommand,
} from '@aws-sdk/client-cognito-identity-provider';

const cognitoMock = mockClient(CognitoIdentityProviderClient);

beforeEach(() => cognitoMock.reset());
```

---

## 5. Test Strategy

### Pure Functions — no mocks
```js
// createUser.test.mjs
import { buildUser } from './createUser.mjs';

describe('buildUser', () => {
    it('should build user with valid input', () => {
        const user = buildUser({ email: 'a@b.com', name: 'Alice' });
        expect(user.email).toBe('a@b.com');
    });

    it('should throw when email is missing', () => {
        expect(() => buildUser({ email: '', name: 'Alice' })).toThrow();
    });
});
```

### Handler — mock AWS SDK clients, verify response format
```js
// createUser.test.mjs
import { mockClient } from 'aws-sdk-client-mock';
import { CognitoIdentityProviderClient, AdminCreateUserCommand } from '@aws-sdk/client-cognito-identity-provider';
import handler from './createUser.mjs';

const cognitoMock = mockClient(CognitoIdentityProviderClient);

describe('createUser Lambda Handler', () => {
    beforeEach(() => {
        cognitoMock.reset();
        process.env.USER_POOL_ID = 'us-east-1_testPool';
    });

    afterEach(() => {
        delete process.env.USER_POOL_ID;
    });

    it('should return 201 on success', async () => {
        cognitoMock.on(AdminCreateUserCommand).resolves({
            User: { Username: 'a@b.com' },
        });
        const result = await handler({ body: JSON.stringify({ email: 'a@b.com', name: 'Alice' }) });
        expect(result.statusCode).toBe(201);
    });

    it('should return 400 on invalid input', async () => {
        const result = await handler({ body: JSON.stringify({ email: '' }) });
        expect(result.statusCode).toBe(400);
    });
});
```

### Integration Tests (MiniStack)
Use `ministack-deploy.skill.md` for setup. In unit tests, mock the SDK client.

---

## 6. `beforeEach` / `afterEach` Pattern

Always set and tear down env vars to prevent test pollution:

```js
beforeEach(() => {
    process.env.USER_POOL_ID = 'us-east-1_testPool';
    process.env.TABLE_NAME = 'test-table';
});

afterEach(() => {
    delete process.env.USER_POOL_ID;
    delete process.env.TABLE_NAME;
});
```

---

## 7. `describe` / `it` Structure

```js
describe('HandlerName', () => {
    describe('success paths', () => {
        it('should return 201 when user is created', async () => { ... });
    });

    describe('failure paths', () => {
        it('should return 400 when email is missing', async () => { ... });
        it('should return 500 when Cognito throws', async () => { ... });
    });
});
```

Test name describes behaviour: ✅ `"should return 400 when email is missing"` ❌ `"test line 23"`.

---

## 8. Registering a New Lambda in `jest.config.mjs`

Every new Lambda test suite must be registered in `src/jest.config.mjs`:

```js
// src/jest.config.mjs
export default {
    projects: [
        project('archref'),     // existing
        project('archref-go'),  // existing
        // Add new stacks here:
        project('myNewStack'),
    ],
    collectCoverage: true,
    coverageDirectory: '<rootDir>/coverage',
};
```

The `project('name')` helper creates a config matching `<rootDir>/{name}/**/*.test.mjs`.

---

## 9. Coverage Requirement

- Minimum **90% branch coverage** per Lambda.
- Check coverage:

```bash
cd src && npm run test:coverage
# HTML report: src/coverage/lcov-report/index.html
```

---

## 10. Running Tests

```bash
# Inside Docker — recommended
cd src && npm run qa:node         # lint + format + tests with coverage

# Single Lambda
cd src && npx jest --testPathPattern=createUser

# All tests
cd src && npm test
```

---

## 11. Common Mistakes

1. **Not setting `process.env` in `beforeEach`** — Lambda code reads env vars at module load or in the handler; if not set before import, the module fails silently or uses stale values.

2. **Importing the module before `jest.unstable_mockModule`** — For `.mjs` files, the mock must be declared before the dynamic `import()`. Static `import` at the top of the file always runs before the mock is registered.

3. **Not awaiting async assertions** — Missing `await` on async Jest matchers or handler calls causes the test to pass even when it should fail.

4. **Not calling `cognitoMock.reset()` in `beforeEach`** — Stale mock responses from a previous test bleed into subsequent tests.

---

## 12. Rules / Checklist

- [ ] `jest.unstable_mockModule` declared before dynamic `import()` of the module under test.
- [ ] `beforeEach`/`afterEach` sets and tears down all `process.env` vars.
- [ ] `cognitoMock.reset()` (or equivalent) called in `beforeEach`.
- [ ] Test names describe behaviour, not implementation.
- [ ] Lambda registered in `jest.config.mjs` `projects` array.
- [ ] ≥ 90% branch coverage per Lambda.
- [ ] `npm run qa:node` passes from `src/`.
