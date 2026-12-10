# @planck-climate/planck-cdk Package Reference

This skill centralizes all knowledge about the `@planck-climate/planck-cdk` npm package.

> **⚠️ Status: Deprecated for new code.** Do not import from `@planck-climate/planck-cdk` in new files. Use raw `aws-cdk-lib` v2 constructs exclusively. This skill serves as a reference for understanding legacy code and as a migration guide.

---

## 1. Package Overview

`@planck-climate/planck-cdk` is a custom CDK constructs library that wraps native AWS CDK v2 resources with:
- Automatic stage-prefixed naming (`${STAGE}-${name}`)
- Sensible default configurations
- Simplified constructor signatures

**License:** Internal PaperClipAI package (not published to public npm).

---

## 2. Wrapper API Surface

The package provides these wrapper classes:

| Wrapper | Wraps | Key Behavior |
|---|---|---|
| `Lambda` | `aws-cdk-lib/aws-lambda.Function` | Auto stage-prefix, `zip: true` bundling, auto-handler |
| `Table` | `aws-cdk-lib/aws-dynamodb.Table` | Auto stage-prefix, PAY_PER_REQUEST billing |
| `Bucket` | `aws-cdk-lib/aws-s3.Bucket` | Auto stage-prefix, BLOCK_ALL public access |
| `RestApi` | `aws-cdk-lib/aws-apigateway.RestApi` | Auto stage-prefix |
| `Secret` | `aws-cdk-lib/aws-secretsmanager.Secret` | Auto stage-prefix |

### 2.1 Lambda Wrapper

```js
import { Lambda } from '@planck-climate/planck-cdk';

this.createUserLambda = new Lambda({
    name: 'createUser',
    asset: {
        code: ['createUser.mjs', 'createUserValidator.mjs'],
        workDir: `${workdir}/lambdas/createUser`,
        zip: true,       // bundles listed files into a Lambda zip
    },
    stack: this.stack,   // parent stack for resource scope
    env: {
        USER_POOL_ID: this.userPool.userPoolId,
    },
});
// Result: functionName = `${stage}-createUser`
// Handler auto-set to: createUser.default
```

**Go Lambda variant:**

```js
import { RuntimeFamily } from 'aws-cdk-lib/aws-lambda';
import { Lambda } from '@planck-climate/planck-cdk';

this.myLambda = new Lambda({
    name: 'myLambdaName',
    asset: {
        workDir: `${this.workdir}/lambdas`,
        runtime: { family: RuntimeFamily.GO },
    },
    stack: this.stack,
    env: { USER_POOL_ID: process.env.USER_POOL_ID },
});
// Packages pre-compiled `bootstrap` binary for PROVIDED_AL2023 runtime
```

### 2.2 Table Wrapper

```js
import { Table } from '@planck-climate/planck-cdk';

this.userTable = new Table({
    name: 'users',
    partitionKey: { name: 'id', type: 'string' },
    stack: this.stack,
});
// Result: tableName = `${stage}-userstable`
// Billing: PAY_PER_REQUEST
```

### 2.3 Bucket Wrapper

```js
import { Bucket } from '@planck-climate/planck-cdk';

this.assetBucket = new Bucket({
    name: 'assets',
    stack: this.stack,
});
// Result: bucketName = `${stage}-assetsbucket`
// BlockPublicAccess: BLOCK_ALL
```

### 2.4 RestApi Wrapper

```js
import { RestApi } from '@planck-climate/planck-cdk';

this.api = new RestApi({
    name: 'myApi',
    stack: this.stack,
});
// Result: restApiName = `${stage}-myApi-api`
```

### 2.5 Secret Wrapper

```js
import { Secret } from '@planck-climate/planck-cdk';

this.dbSecret = new Secret({
    name: 'db-credentials',
    stack: this.stack,
});
// Result: secretName = `${stage}-db-credentials-secret`
```

---

## 3. Naming Convention (Legacy)

The package automatically prefixes all resource names with `${STAGE}-`:

| Wrapper | Name Pattern | Example (`STAGE=dev`) |
|---|---|---|
| `Lambda` | `${stage}-{name}` | `dev-createUser` |
| `Table` | `${stage}-{name}table` | `dev-userstable` |
| `Bucket` | `${stage}-{name}bucket` | `dev-assetsbucket` |
| `RestApi` | `${stage}-{name}api` | `dev-myApiapi` |
| `Secret` | `${stage}-{name}secret` | `dev-db-credentialssecret` |

> **Note:** The current project convention is `${stage}-{name}{suffix}` with **explicit** naming. See `devops-cdk-nodejs.skill.md` §4 for the current naming standard.

---

## 4. Migration Guide: Wrapper → Native CDK

### 4.1 Lambda (Node.js)

**Before (planck-cdk):**
```js
import { Lambda } from '@planck-climate/planck-cdk';
this.lambda = new Lambda({
    name: 'createUser',
    asset: {
        code: ['createUser.mjs'],
        workDir: `${workdir}/lambdas/createUser`,
        zip: true,
    },
    stack: this.stack,
    env: { TABLE_NAME: table.tableName },
});
```

**After (native CDK):**
```js
import { Function, Code, Runtime } from 'aws-cdk-lib/aws-lambda';
import { join } from 'path';

this.lambda = new Function(this, `${stage}-createUser`, {
    functionName: `${stage}-createUser`,
    runtime: Runtime.NODEJS_24_X,
    handler: 'createUser.default',
    code: Code.fromAsset(join(__dirname, '../lambdas/createUser')),
    environment: { TABLE_NAME: table.tableName },
});
```

### 4.2 Lambda (Go)

**Before (planck-cdk):**
```js
import { Lambda } from '@planck-climate/planck-cdk';
this.lambda = new Lambda({
    name: 'processItem',
    asset: {
        workDir: `${workdir}/lambdas`,
        runtime: { family: RuntimeFamily.GO },
    },
    stack: this.stack,
});
```

**After (native CDK):**
```js
import { Function, Code, Runtime, Architecture } from 'aws-cdk-lib/aws-lambda';
import { join } from 'path';

this.lambda = new Function(this, `${stage}-processItem`, {
    functionName: `${stage}-processItem`,
    runtime: Runtime.PROVIDED_AL2023,
    handler: 'bootstrap',
    code: Code.fromAsset(join(__dirname, '../lambdas/processItem')),
    architecture: Architecture.X86_64,
});
```

### 4.3 DynamoDB Table

**Before (planck-cdk):**
```js
import { Table } from '@planck-climate/planck-cdk';
this.table = new Table({ name: 'users', partitionKey: { name: 'id', type: 'string' }, stack: this.stack });
```

**After (native CDK):**
```js
import { Table, AttributeType, BillingMode } from 'aws-cdk-lib/aws-dynamodb';
import { RemovalPolicy } from 'aws-cdk-lib';

this.table = new Table(this, `${stage}-userstable`, {
    tableName: `${stage}-userstable`,
    partitionKey: { name: 'id', type: AttributeType.STRING },
    billingMode: BillingMode.PAY_PER_REQUEST,
    removalPolicy: RemovalPolicy.DESTROY,
});
```

### 4.4 S3 Bucket

**Before (planck-cdk):**
```js
import { Bucket } from '@planck-climate/planck-cdk';
this.bucket = new Bucket({ name: 'assets', stack: this.stack });
```

**After (native CDK):**
```js
import { Bucket, BlockPublicAccess } from 'aws-cdk-lib/aws-s3';

this.bucket = new Bucket(this, `${stage}-assetsbucket`, {
    bucketName: `${stage}-assetsbucket`,
    blockPublicAccess: BlockPublicAccess.BLOCK_ALL,
    removalPolicy: RemovalPolicy.DESTROY,
});
```

### 4.5 REST API

**Before (planck-cdk):**
```js
import { RestApi } from '@planck-climate/planck-cdk';
this.api = new RestApi({ name: 'myApi', stack: this.stack });
```

**After (native CDK):**
```js
import { RestApi, LambdaIntegration } from 'aws-cdk-lib/aws-apigateway';

this.api = new RestApi(this, `${stage}-myApi-api`, {
    restApiName: `${stage}-myApi-api`,
});
```

### 4.6 Secrets Manager

**Before (planck-cdk):**
```js
import { Secret } from '@planck-climate/planck-cdk';
this.secret = new Secret({ name: 'db-credentials', stack: this.stack });
```

**After (native CDK):**
```js
import { Secret } from 'aws-cdk-lib/aws-secretsmanager';

this.secret = new Secret(this, `${stage}-db-credentials-secret`, {
    secretName: `${stage}-db-credentials-secret`,
});
```

---

## 5. Quick Reference: Import Map

| planck-cdk Wrapper | Native CDK Import |
|---|---|
| `Lambda` | `Function` from `aws-cdk-lib/aws-lambda` |
| `Table` | `Table` from `aws-cdk-lib/aws-dynamodb` |
| `Bucket` | `Bucket` from `aws-cdk-lib/aws-s3` |
| `RestApi` | `RestApi` from `aws-cdk-lib/aws-apigateway` |
| `Secret` | `Secret` from `aws-cdk-lib/aws-secretsmanager` |

---

## 6. Cross-References

- `devops-cdk-nodejs.skill.md` — CDK construct patterns using native CDK (current standard)
- `devops-reference-implementation-notes.skill.md` — Implementation notes with native CDK examples
- `lambda-nodejs.skill.md` — Node.js Lambda development (native CDK)
- `lambda-go.skill.md` — Go Lambda development (native CDK)
