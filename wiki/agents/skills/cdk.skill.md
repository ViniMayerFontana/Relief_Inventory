# CDK Resource Naming and Project Conventions

Central reference for CDK-specific project conventions: project name, stack structure, and three-part AWS resource naming.

> Cross-references: `devops-cdk-nodejs.skill.md` (construct patterns, Lambda provisioning, IAM grants) · `nodejs.skill.md` (Node.js runtime, ES Modules)

---

## 1. When to Use This Skill

- Creating or modifying CDK stacks or constructs.
- Defining AWS resource names for any new infrastructure.
- Onboarding a new project or stack.

---

## 2. Project Name

### 2.1 Mandatory Definition

The **project name** is required for all CDK work. It must be declared in `src/package.json` under the `name` field.

```json
{
    "name": "archref"
}
```

### 2.2 Usage

The project name serves as the **default stack name** for the primary CDK stack. Additional stacks may be added to the project and should use descriptive short names (e.g., `auth`, `data`, `frontend`).

---

## 3. Stack Structure

```
src/
├── main.mjs                  # CDK app entry — creates Stage, instantiates stacks
├── stacks.mjs                # Exports all stack classes
├── {stackName}/
│   ├── {stackName}Constructor.mjs   # CDK construct
│   ├── {name}Stack.mjs              # CDK stack
│   ├── {name}Validator.mjs          # Joi validation (if needed)
│   ├── {name}Constructor.test.mjs   # Tests
│   └── lambdas/                     # Lambda handlers
└── ...
```

---

## 4. AWS Resource Naming Convention

All AWS resources must follow the **three-part scope** pattern:

```
${stage}-${stackName}-${componentName}-${suffix}
```

| Segment | Description | Examples |
|---|---|---|
| `stage` | Deployment stage | `dev`, `stg`, `prd`, `local` |
| `stackName` | CDK stack name | `archref`, `auth`, `data` |
| `componentName` | Resource's functional name | `image`, `user`, `api`, `auth` |
| `suffix` | Abbreviated resource type | `bucket`, `table`, `fn`, `api`, `pool` |

### Examples

| Resource | Name | Construct Logical ID |
|---|---|---|
| S3 Bucket | `dev-archref-image-bucket` | `dev-archref-imageBucket` |
| DynamoDB Table | `stg-auth-user-table` | `stg-auth-userTable` |
| REST API | `prd-archref-api` | `prd-archrefRestApi` |
| Lambda | `dev-archref-create-user-fn` | `dev-archref-create-userFn` |
| Cognito User Pool | `dev-archref-user-pool` | `dev-archref-userPool` |

```js
const stage = process.env.STAGE;
const stackName = 'archref';

// Construct logical ID: ${stage}-${stackName}-${componentName}Component
new Table(this, `${stage}-${stackName}-usersTable`, {
    // AWS resource name: ${stage}-${stackName}-${componentName}-${suffix}
    tableName: `${stage}-${stackName}-users-table`,
});

new Function(this, `${stage}-${stackName}-createUserFn`, {
    functionName: `${stage}-${stackName}-create-user-fn`,
});
```

---

## 5. Implementation Notes

- For full construct implementation patterns (validation, IAM grants, `CfnOutput`, Lambda provisioning), see [`devops-cdk-nodejs.skill.md`](../skills/devops-cdk-nodejs.skill.md).
- For Node.js runtime version and ES Module requirements, see [`nodejs.skill.md`](../skills/nodejs.skill.md).
- For Lambda-specific development patterns (handler patterns, Joi validation), see [`lambda-nodejs.skill.md`](../skills/lambda-nodejs.skill.md).
- Do **not** import from `@planck-climate/planck-cdk` — use raw `aws-cdk-lib` constructs (see [`planck-cdk-package.skill.md`](../skills/planck-cdk-package.skill.md) for migration guide).
