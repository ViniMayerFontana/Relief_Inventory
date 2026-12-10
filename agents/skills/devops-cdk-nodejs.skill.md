# DevOps NodeJS CDK AWS Skill

Gives the `devops-cdk` agent complete instructions for provisioning AWS infrastructure using raw CDK v2 (ES Modules `.mjs`) in this project: file layout, naming conventions, construct patterns, IAM grants, stack outputs, and QA gates.

> Cross-references: `devops-reference-implementation-notes.skill.md` · `dev-bestpractices.skill.md`

---

## 1. When to Use This Skill

- Creating or modifying CDK Constructs or Stacks.
- Provisioning Lambda, DynamoDB, S3, API Gateway, or Cognito resources.
- Wiring IAM grants between resources.
- Writing or updating CDK tests.

---

## 2. CDK File Layout

```
src/archref/{name}/
├── {name}Constructor.mjs    # CDK Construct class (extends Construct)
├── {name}Stack.mjs          # CDK Stack class (extends Stack)
├── {name}Validator.mjs      # Joi validation for constructor props (if needed)
└── {name}Constructor.test.mjs # CDK construct tests
src/stacks.mjs               # exports all stacks
src/main.mjs                 # creates Stage and instantiates stacks
```

---

## 3. Never Import `@planck-climate/planck-cdk` in New Files

> ⛔ **Prohibited:** `import { Lambda } from '@planck-climate/planck-cdk'`
>
> See [`planck-cdk-package.skill.md`](../skills/planck-cdk-package.skill.md) for a migration guide to native CDK.

All new infrastructure code must use **raw `aws-cdk-lib` constructs** only:

```js
// ✅ correct — raw CDK v2
import { Function, Code, Runtime } from 'aws-cdk-lib/aws-lambda';
import { Table, AttributeType, BillingMode } from 'aws-cdk-lib/aws-dynamodb';
import { RestApi, LambdaIntegration } from 'aws-cdk-lib/aws-apigateway';

// ❌ prohibited — see planck-cdk-package.skill.md for migration guide
import { Lambda } from '@planck-climate/planck-cdk';
```

---

## 4. Resource Naming Convention

This project uses a **dual naming convention** — separate patterns for CDK construct logical IDs and AWS resource names. Both patterns follow a **three-part scope** (`${stage}-${stackName}-${componentName}`) to support multi-stack projects.

### 4.1 Construct Logical ID — `{stage}-{stackName}-{componentName}Component`

The first argument to any CDK construct (the logical ID within the CDK app) must follow the pattern:

```
{stage}-{stackName}-{componentName}Component
```

Examples: `dev-archref-restApi`, `dev-archref-imageTable`, `dev-archref-createUserFn`, `stg-auth-userPool`

```js
const stage = process.env.STAGE; // always read from env
const stackName = 'archref';

new Function(this, `${stage}-${stackName}-createUserFn`, {
    functionName: `${stage}-${stackName}-create-user-fn`,
    ...
});
```

### 4.2 AWS Resource Name — `{stage}-{stackName}-{componentName}-{suffix}`

The human-readable AWS resource name (e.g., `functionName`, `tableName`, `restApiName`) follows `${stage}-${stackName}-${componentName}-${suffix}`:

| Resource | CDK Construct | Name Pattern |
|---|---|---|
| Lambda | `Function` | `${stage}-{stackName}-{componentName}-fn` |
| DynamoDB | `Table` | `${stage}-{stackName}-{componentName}-table` |
| S3 Bucket | `Bucket` | `${stage}-{stackName}-{componentName}-bucket` |
| REST API | `RestApi` | `${stage}-{stackName}-{componentName}-api` |
| Cognito User Pool | `UserPool` | `${stage}-{stackName}-{componentName}-pool` |
| Secret | `Secret` | `${stage}-{stackName}-{componentName}-secret` |

```js
const stage = process.env.STAGE;
const stackName = 'archref';

// Construct logical ID: ${stage}-${stackName}-${componentName}Component
new Function(this, `${stage}-${stackName}-createUserFn`, {  // ← logical ID: Component pattern
    functionName: `${stage}-${stackName}-create-user-fn`,    // ← AWS name: three-part scope
    ...
});

// Construct logical ID: ${stage}-${stackName}-${componentName}Component
new Table(this, `${stage}-${stackName}-usersTable`, {        // ← logical ID: Component pattern
    tableName: `${stage}-${stackName}-users-table`,          // ← AWS name: three-part scope
    ...
});
```

> See [`cdk.skill.md`](../skills/cdk.skill.md) for full naming convention reference and examples.

---

## 5. Construct Pattern

```js
/* eslint-disable no-new */
// archrefConstructor.mjs — CDK Construct.
// Provisions Lambda + DynamoDB + REST API for archref feature.

import { Construct } from 'constructs';
import { CfnOutput } from 'aws-cdk-lib';
import { Function, Code, Runtime } from 'aws-cdk-lib/aws-lambda';
import { Table, AttributeType, BillingMode } from 'aws-cdk-lib/aws-dynamodb';

export default class ArchrefConstructor extends Construct {
    constructor(scope, id, props) {
        super(scope, id);
        ArchrefConstructor.validate(process.env, props);

        const { name } = props;
        this.name = name;
        this.stack = scope;

        const stage = process.env.STAGE;

        this.table = new Table(this, `${stage}-${name}Table`, { // ← Component pattern
            tableName: `${stage}-${name}table`,
            partitionKey: { name: 'id', type: AttributeType.STRING },
            billingMode: BillingMode.PAY_PER_REQUEST,
        });

        this.output();
    }

    output = () => {
        new CfnOutput(this, 'TableName', {
            value: this.table.tableName,
            description: 'DynamoDB table name',
        });
    };

    static validate = (env, props) => {
        const { error } = Joi.object({
            STAGE: Joi.string().required(),
            name: Joi.string().required(),
        }).validate({ ...env, ...props }, { abortEarly: false });
        if (error) throw new Error(`Validation failed: ${error.details.map(d => d.message).join(', ')}`);
    };
}
```

---

## 6. Lambda Provisioning (Raw CDK)

```js
import { Function, Code, Runtime } from 'aws-cdk-lib/aws-lambda';
import * as path from 'path';

this.lambda = new Function(this, `${stage}-${name}Lambda`, { // ← Component pattern
    functionName: `${stage}-${name}`,
    runtime: Runtime.NODEJS_24_X,
    handler: `${name}.default`,
    code: Code.fromAsset(path.join(__dirname, `../lambdas/${name}`)),
    environment: {
        TABLE_NAME: this.table.tableName,
    },
});

this.table.grantReadWriteData(this.lambda);
```

For Go Lambdas:
```js
import { Function, Code, Runtime } from 'aws-cdk-lib/aws-lambda';

this.goLambda = new Function(this, `${stage}-${name}GoLambda`, { // ← Component pattern
    functionName: `${stage}-${name}`,
    runtime: Runtime.PROVIDED_AL2023,
    handler: 'bootstrap',
    code: Code.fromAsset(path.join(__dirname, `../archref-go/lambdas/${name}`)),
    architecture: Architecture.X86_64,
});
```

---

## 7. DynamoDB, S3, API Gateway, Cognito (Raw CDK)

```js
// DynamoDB
import { Table, AttributeType, BillingMode } from 'aws-cdk-lib/aws-dynamodb';
const table = new Table(this, `${stage}-${name}Table`, { // ← Component pattern
    tableName: `${stage}-${name}table`,
    partitionKey: { name: 'id', type: AttributeType.STRING },
    billingMode: BillingMode.PAY_PER_REQUEST,
});

// S3
import { Bucket, BlockPublicAccess } from 'aws-cdk-lib/aws-s3';
const bucket = new Bucket(this, `${stage}-${name}Bucket`, { // ← Component pattern
    bucketName: `${stage}-${name}bucket`,
    blockPublicAccess: BlockPublicAccess.BLOCK_ALL,
});

// API Gateway
import { RestApi, LambdaIntegration, AuthorizationType } from 'aws-cdk-lib/aws-apigateway';
const api = new RestApi(this, `${stage}-${name}Api`, { // ← Component pattern
    restApiName: `${stage}-${name}api`
});
const resource = api.root.addResource('users');
resource.addMethod('POST', new LambdaIntegration(this.lambda));

// Cognito User Pool
import { UserPool, UserPoolClient } from 'aws-cdk-lib/aws-cognito';
const userPool = new UserPool(this, `${stage}-${name}UserPool`, { // ← Component pattern
    userPoolName: `${stage}-${name}user-pool`,
    selfSignUpEnabled: false,
    signInAliases: { email: true },
});
```

---

## 8. IAM Grant Patterns

```js
// ✅ Prefer built-in grant methods
this.table.grantReadWriteData(this.lambda);
this.bucket.grantRead(this.lambda);
this.userPool.grant(this.lambda, 'cognito-idp:AdminCreateUser');

// Use addToRolePolicy only when no grant method exists
import { PolicyStatement, Effect } from 'aws-cdk-lib/aws-iam';
this.lambda.addToRolePolicy(new PolicyStatement({
    effect: Effect.ALLOW,
    actions: ['ses:SendEmail'],
    resources: [`arn:aws:ses:${region}:${account}:identity/*`],
}));

// ❌ wildcard actions
this.lambda.addToRolePolicy(new PolicyStatement({
    actions: ['*'], // prohibited
    resources: ['*'],
}));
```

---

## 9. `CfnOutput` Pattern

Every deployed resource must be exported via `CfnOutput` in the construct's `output()` method:

```js
output = () => {
    new CfnOutput(this, 'ApiUrl', {
        value: this.api.url,
        description: 'REST API endpoint URL',
    });
    new CfnOutput(this, 'TableName', {
        value: this.table.tableName,
        description: 'DynamoDB table name',
    });
};
```

---

## 10. QA Gates — Run Before Every Delivery

```bash
cd src
npm run cdk:run:stack   # CDK synthesis with cdk-nag validation — must exit 0 with no warnings
npm run sec:kguard # Security SAST scan (from project root)
npm run sec:semgrep # Semgrep code pattern analysis (from project root)

# After deploying to MiniStack:
npx cdk deploy --all --require-approval never
```

---

## 11. Rules / Checklist

- [ ] No `@planck-climate/planck-cdk` in new files (see [`planck-cdk-package.skill.md`](../skills/planck-cdk-package.skill.md) for migration guide).
- [ ] All resource names follow `${stage}-${stackName}-${componentName}-${suffix}` pattern.
- [ ] All construct logical IDs follow `${stage}-${stackName}-${componentName}Component` pattern (e.g., `dev-archref-restApi`, `dev-archref-imageTable`).
- [ ] `process.env.STAGE` used for all resource name prefixes.
- [ ] Project convention: Node.js 25 for CDK synthesis and Lambda development.
- [ ] Static `validate(env, props)` method present in every Construct.
- [ ] `output()` method present with `CfnOutput` for every deployed resource.
- [ ] IAM grants use built-in methods; no wildcard `*` actions.
- [ ] `/* eslint-disable no-new */` at top of Construct and Stack files.
- [ ] `npm run cdk:run:stack` exits 0 with no warnings.
