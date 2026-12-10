# Tests for CDK Stacks Skill

Gives the `devops-cdk` agent complete instructions for writing unit tests for CDK Constructs and Stacks using Jest in this project: file layout, `Template.fromStack` synthesis, fine-grained assertions, snapshot tests, and how to run and register CDK tests.

> Cross-references: `skill-devops-cdk-nodejs.skill.md` · `dev-bestpractices.skill.md`

---

## 1. When to Use This Skill

- Writing tests for a new or existing CDK Construct.
- Asserting that specific AWS resources are provisioned with correct properties.
- Adding or updating snapshot tests for CDK Stacks.

---

## 2. Test File Layout

```
src/archref/{name}/
├── {name}Constructor.mjs          # CDK Construct under test
└── {name}Constructor.test.mjs     # CDK construct unit tests
```

---

## 3. Synthesizing a Stack in a Test

```js
/* eslint-disable no-new, no-undef */
import { Stack, App } from 'aws-cdk-lib';
import { Template } from 'aws-cdk-lib/assertions';
import MyConstructor from './MyConstructor.mjs';

describe('MyConstructor', () => {
    let template;

    beforeAll(() => {
        process.env.STAGE = 'test';
        const app = new App();
        const stack = new Stack(app, 'TestStack');
        new MyConstructor(stack, 'MyConstruct', { name: 'myname' });
        template = Template.fromStack(stack);
    });

    afterAll(() => {
        delete process.env.STAGE;
    });
});
```

Initialize the app, stack, construct, and synthesized template in `beforeAll` when
the setup is shared by the test suite. Stack construction and synthesis can be
slow, so repeating them in `beforeEach` unnecessarily degrades test performance.
Use `beforeEach` only when a test requires fresh mutable state or a distinct stack.

---

## 4. Fine-Grained Assertions

Use `aws-cdk-lib/assertions` `Template` methods. **Prefer fine-grained assertions over snapshots.**

```js
// Assert a Lambda function exists with specific properties
template.hasResourceProperties('AWS::Lambda::Function', {
    FunctionName: 'test-myname',
    Runtime: 'nodejs24.x',
    Handler: 'myname.default',
});

// Assert a DynamoDB table exists
template.hasResourceProperties('AWS::DynamoDB::Table', {
    TableName: 'test-myname-table',
    BillingMode: 'PAY_PER_REQUEST',
});

// Assert exact resource count
template.resourceCountIs('AWS::Lambda::Function', 3);
template.resourceCountIs('AWS::S3::Bucket', 1);

// Assert API Gateway
template.hasResourceProperties('AWS::ApiGateway::RestApi', {
    Name: 'test-myname-api',
});
```

---

## 5. IAM Policy Assertions

```js
// Assert specific IAM actions are granted
template.hasResourceProperties('AWS::IAM::Policy', {
    PolicyDocument: {
        Statement: expect.arrayContaining([
            expect.objectContaining({
                Action: expect.arrayContaining(['dynamodb:PutItem', 'dynamodb:GetItem']),
                Effect: 'Allow',
            }),
        ]),
    },
});
```

---

## 6. `CfnOutput` Assertions

```js
// Assert a CfnOutput exists with the correct export
template.hasOutput('TableName', {
    Description: 'DynamoDB table name',
});

// Assert output value references correct resource
template.hasOutput('ApiUrl', {});
```

---

## 7. Snapshot Tests

```js
it('should match snapshot', () => {
    expect(template.toJSON()).toMatchSnapshot();
});
```

**When to use snapshot vs. fine-grained:**

| Approach | When to Use |
|---|---|
| Fine-grained (`hasResourceProperties`) | Preferred — asserts specific required properties; does not break on unrelated changes |
| Snapshot (`toMatchSnapshot`) | Only for overall structure validation of stable, rarely-changing constructs |

⚠️ Snapshot tests break on **any** change to the template (including auto-generated names). Use sparingly. Update with `npx jest --updateSnapshot`.

---

## 8. Registering a CDK Test Suite in `jest.config.mjs`

CDK test files are automatically picked up if the construct is in a registered project directory. All CDK constructs live under `src/archref/`, which is already registered.

To add a new stack project:
```js
// src/jest.config.mjs
export default {
    projects: [
        project('archref'),       // picks up archref/**/*.test.mjs
        project('archref-go'),    // picks up archref-go/**/*.test.mjs
        project('myNewStack'),    // new stack
    ],
};
```

---

## 9. Coverage Requirement

- Minimum **80% line coverage** for Construct files.
- Critical resource properties (names, runtimes, billing modes) must have explicit fine-grained assertions.

---

## 10. Running CDK Tests

```bash
# Inside Docker — recommended
cd src && npm run qa:node         # lint + format + tests (includes CDK tests)

# Single construct
cd src && npx jest --testPathPattern=ArchrefConstructor

# All tests
cd src && npm test
```

---

## 11. Common Mistakes

1. **Initializing the stack in `beforeEach`** — Stack construction and synthesis can be slow. Set required environment variables and create shared stack fixtures in `beforeAll`; clean them up in `afterAll`. Use `beforeEach` only for test-specific state.

2. **Using snapshot tests for frequently changing constructs** — Snapshot tests break every time an unrelated resource in the stack changes (e.g., a Lambda version ARN). Use fine-grained assertions for properties you care about.

3. **Not calling `new App()` before `new Stack()`** — CDK requires an `App` as the root; without it, synthesis fails with a confusing error about missing scope.

4. **Asserting auto-generated logical IDs** — CDK logical IDs (e.g., `MyLambdaABCDEF12`) are auto-generated and unstable. Assert on `FunctionName`, `TableName`, or other explicit properties instead.

---

## 12. Rules / Checklist

- [ ] `beforeAll` sets required environment variables and initializes shared stack fixtures; `afterAll` cleans them up.
- [ ] `beforeEach` is used only for test-specific mutable state or tests that require a fresh stack.
- [ ] `new App()` created before `new Stack()` in tests.
- [ ] `Template.fromStack(stack)` used to synthesize the template.
- [ ] Fine-grained assertions used for all critical resource properties.
- [ ] Snapshot tests used sparingly; only for stable constructs.
- [ ] IAM policy assertions present for all Lambda grants.
- [ ] `CfnOutput` assertions present for all declared outputs.
- [ ] ≥ 80% line coverage for Construct files.
- [ ] `npm run qa:node` passes from `src/`.
