# ArchRef 2.0 Project Skill

This skill guides agents in using and initializing projects based on the **ArchRef 2.0** template (AWS CDK with Node.js/Go Lambdas). It standardizes container naming, script synchronization, and project-specific delivery rules.

---

## 1. Project Initialization

All projects starting under this framework must follow these standards.

> **Execution:** CDK builds, Go compilation, and deployments run directly on the host toolchain. MiniStack references are [`ministack-deploy.skill.md`](../skills/ministack-deploy.skill.md).

### 1.1 CI/CD Pipeline Initialization

Before using the project, initialize the GitHub Actions workflow from its template:

1. **Copy the template:**
   ```bash
   cp .github/workflows/deploy.yml.template .github/workflows/deploy.yml
   ```

2. **Update project-specific values** in the copied `deploy.yml`:
   - Replace `archref` in the workflow name and stack references with `<project-name>`
   - Update environment variable mappings (`vars.*` and `secrets.*`) to match GitHub Environment configuration
   - Adjust the `cdk deploy` stack pattern (e.g., `"MainStage-${{ env.STAGE }}/*"`) if your stack prefix differs

3. **Create GitHub Environments** (`dev`, `test`, `prod`) with matching:
   - **Variables** (`vars.*`): `ACCOUNT`, `REGION`, `HOSTED_ZONE_ID`, `DOMAIN_ZONE_NAME`, `DEEPSEEK_BASE_URL`, `DEEPSEEK_MODEL`
   - **Secrets** (`secrets.*`): `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, `GH_TOKEN`

See `env/.env.template` for annotations mapping each variable to its GitHub source (`@github-var`, `@github-secret`).

### 1.2 Stack Renaming and Cleanup
During project initialization, the sample stacks must be renamed to match the project name and unnecessary runtimes should be removed.

- **Action 1 (Rename)**: Rename `src/archref` and `src/archref-go` to `src/<project-name>` and `src/<project-name>-go`. Update all internal imports and class names accordingly.
- **Action 2 (Cleanup)**:
  - If the project will use **only Go lambdas**: Delete the `src/archref` (Node.js) directory.
  - If the project will use **only NodeJS lambdas**: Delete the `src/archref-go` directory.

---

## 2. Project Reference

A template project for creating AWS CDK applications with Lambda functions, API Gateway, and infrastructure as code. This project includes a sample stack (`archref`) to demonstrate the basic structure and development workflow.

### 2.1 Overview
This template includes:
- Sample CDK stack with Lambda and API Gateway
- Testing infrastructure with Jest
- Build and deployment scripts
- Environment configuration setup

**For AI Agents**: This project follows AWS CDK best practices using **explicit CDK v2 constructs** (no wrapper libraries). Do **NOT** use `@planck-climate/planck-cdk` in new code — use raw CDK v2 constructs only. See [`planck-cdk-package.skill.md`](../skills/planck-cdk-package.skill.md) for a migration guide if working with legacy code.

### 2.2 CDK Initialization Flow

The following sequence diagram illustrates the CDK application startup flow — from `main.mjs` through stack and constructor initialization:

```mermaid
sequenceDiagram
    participant Main
    participant Stack
    participant Constructor

    Main->>Main: Import env files
    Main->>Stack: Instantiate stacks
    Stack->>Constructor: load constructor
    Constructor->>Constructor: Validate attributes (call validator)
    Constructor->>Constructor: Instantiate components
    Constructor->>Constructor: print output
```

> **Source:** [`kb/concepts/archref-sequence-diagram.mermaid`](../../kb/concepts/archref-sequence-diagram.mermaid)

**Flow explanation (follows the diagram):**
1. **Main imports env files** — `main.mjs` loads environment configuration (account, region, STAGE) via dotenv or similar.
2. **Main creates stacks** — `main.mjs` instantiates each stack class, passing the app context and environment.
3. **Stack loads constructor** — each `{name}Stack.mjs` instantiates its corresponding `{name}Constructor.mjs`, passing props and env.
4. **Constructor validates properties** — the constructor calls its `static validate(env, props)` method using Joi; fails fast if required props are missing.
5. **Constructor creates components** — the constructor provisions all AWS resources (Lambda, DynamoDB, S3, API Gateway, Cognito, etc.) using explicit raw CDK v2 constructs.
6. **Constructor prints output** — the constructor's `output()` method exposes `CfnOutput` values (ARNs, URLs, resource names) for cross-stack consumption and integration tests.

## Project Structure

```
archref-2.0/
├── .github/
│   └── workflows/
│       └── deploy.yml.template   # GitHub Actions workflow template (init before use)
├── AGENTS.md                     # Wiki agent instructions
├── initWindows.ps1               # Windows SSH key setup script
├── package.json                  # Root NPM scripts (wiki, security, formatting)
├── backup/                       # CDK synth backups
├── build/                        # Build outputs (Lambda zips, etc.)
├── env/                          # Environment configuration
│   ├── .env.template             # All vars/secrets template with GitHub annotations
│   ├── cdk-deploy.env            # CDK deployment env (AWS creds)
│   ├── cdk-deploy.env.template   # Template for cdk-deploy.env
│   ├── dev.env                   # Dev environment variables
│   ├── local.env                 # MiniStack dev env
│   ├── prod.env                  # Production environment variables
│   └── test.env                  # Test environment variables
└── src/
    ├── cdk.json                  # CDK configuration
    ├── local.env                 # CDK local environment variables
    ├── main.mjs                  # Main CDK app entry point
    ├── stacks.mjs                # Stack exports
    ├── jest.config.mjs           # Jest test configuration (multi-project)
    ├── eslint.config.mjs         # ESLint flat configuration (no .eslintrc)
    ├── .prettierrc.json          # Prettier configuration
    ├── .npmrc                    # NPM configuration
    ├── .stackignore              # CDK stack ignore patterns
    ├── babel.config.cjs          # Babel configuration
    ├── package.json              # NPM scripts (test, lint, build, deploy)
    ├── specs/                    # OpenAPI specifications (NEW)
    │   ├── README.md             # Specs overview and endpoint reference
    │   └── openapi.yaml          # OpenAPI 3.0/3.1 definition
    ├── archref/                  # Sample stack — Node.js lambdas (rename for your project)
    │   ├── ArchrefConstructor.mjs      # CDK construct (provisions all resources)
    │   ├── ArchrefConstructor.test.mjs # CDK construct tests (Jest)
    │   ├── ArchrefStack.mjs            # CDK stack definition
    │   ├── ArchrefValidator.mjs        # Joi validation schemas
    │   ├── CognitoConstructor.mjs      # Cognito User Pool construct
    │   ├── CognitoValidator.mjs        # Cognito validation schemas
    │   ├── DomainConstructor.mjs       # Domain & hosted zone construct
    │   ├── DomainValidator.mjs         # Domain validation schemas
    │   ├── DomainCognitoConstructor.mjs# Domain + Cognito combined construct
    │   ├── DomainCognitoValidator.mjs  # Domain+Cognito validation schemas
    │   ├── shared/                     # Shared CDK utilities
    │   │   ├── httpMethod.mjs          # HTTP method constants
    │   │   └── stages.mjs             # Stage enum constants
    │   ├── tests/
    │   │   └── integration/            # Integration tests
    │   └── lambdas/                    # Node.js Lambda handlers
    │       ├── archref/                # GET /archref (public health endpoint)
    │       ├── createUser/             # POST /users (Cognito auth)
    │       ├── disableUser/            # PUT /users/{userId}/disable
    │       ├── loginUser/              # POST /login (no auth)
    │       ├── privateLambda/          # GET /private (Cognito auth)
    │       ├── resetPassword/          # POST /users/{userId}/reset-password
    │       └── updateUser/             # PUT /users/{userId}
    ├── archref-go/             # Sample stack — Go lambdas
    │   ├── ArchrefGoConstructor.mjs    # CDK construct (Node.js)
    │   ├── ArchrefGoConstructor.test.mjs# CDK tests (Jest)
    │   ├── ArchrefGoStack.mjs          # CDK stack definition (Node.js)
    │   ├── ArchrefGoValidator.mjs      # CDK validation schemas
    │   └── lambdas/                    # Go Lambda handlers
    │       ├── go.mod
    │       ├── go.sum
    │       ├── Makefile                # Build, test, coverage targets
    │       ├── shared/                 # Shared Go utilities
    │       ├── archrefGo/              # GET /archref-go (public endpoint)
    │       ├── createUserGo/           # POST /users (Cognito auth)
    │       ├── disableUserGo/          # PUT /users/{userId}/disable
    │       ├── loginUserGo/            # POST /login (no auth)
    │       ├── privateEndpointGo/      # GET /private (Cognito auth)
    │       ├── resetPasswordGo/        # POST /users/{userId}/reset-password
    │       └── updateUserGo/           # PUT /users/{userId}
    └── scripts/                # Utility scripts
        ├── archref-test.mjs            # API request test & validation script
        ├── archref-test.env.template   # Env config template for the test script
        ├── archref-testValidator.mjs   # Joi schemas for the test script
        └── s3-force-path-style.cjs     # S3 path-style preload (MiniStack CDK)
```

---

## 3. OpenAPI Specifications

All ArchRef 2.0 projects must include **OpenAPI 3.0+** specifications to document API endpoints, request/response schemas, and authentication patterns.

**For comprehensive OpenAPI specification guidance, see [`openapi-spec.skill.md`](./openapi-spec.skill.md).**

### Quick Reference

**Directory structure:**
```
src/<project>/specs/
├── README.md                       # API overview, authentication, endpoint reference
├── openapi.yaml                    # OpenAPI 3.0/3.1 definition
└── components/                     # (Optional) Reusable schemas
    ├── schemas/
    ├── responses/
    └── parameters/
```

**During project initialization:**
1. Create `src/<project>/specs/` directory
2. Generate `openapi.yaml` using the template in [`openapi-spec.skill.md` §3.1](./openapi-spec.skill.md#31-minimum-viable-openapi-single-file-spec)
3. Create `README.md` using the template in [`openapi-spec.skill.md` §4.1](./openapi-spec.skill.md#41-required-sections)
4. Validate spec against OpenAPI 3.0.3 schema
5. Test curl examples against live API

**Maintenance:**
- When Lambda functions change, update `openapi.yaml` and `README.md` in sync
- Use **Mermaid diagrams** (never ASCII art) in documentation — follow [`mermaid-diagrams.skill.md`](./mermaid-diagrams.skill.md) for writing rules and the mandatory validation gate
- Include **working curl examples** for every endpoint
- Increment `info.version` using semantic versioning

**See [`openapi-spec.skill.md`](./openapi-spec.skill.md) for:**
- Complete file structure and templates (§3)
- README.md template with examples (§4)
- Validation algorithm (§5)
- Mermaid diagram patterns (§6)
- Maintenance workflow (§8)
- Best practices and tools (§9–10)

---

## Quick Start

### 1. Prerequisites

- **Node.js** 24.x or higher
- **Docker** (for MiniStack local AWS emulation — see `ministack-deploy.skill.md`)
- **AWS CLI** configured with credentials (on host)
- **Git** (optional)
- **7zip** or equivalent (for Lambda packaging)

**For AI Agents**: Verify these dependencies are available before proceeding with setup or deployment commands. This project strictly requires Node.js 25.x for CDK synthesis and Lambda development.

### 2. SSH Key Setup (Windows)

Run `initWindows.ps1` to set up SSH keys for GitHub:

```powershell
# From PowerShell as Administrator
.\initWindows.ps1
```

This script:
- Generates an Ed25519 SSH key if one doesn't exist
- Starts the `ssh-agent` service
- Adds the key to the agent
- Outputs the public key — add it to your GitHub account

### 3. Husky Hooks (Pre-Commit / Pre-Push)

The project uses **husky** for git hooks:
- **pre-commit**: Runs `npm run sec:kguard` (security SAST scan), `npm run sec:lint:fix`, and `npm run sec:format:fix`.
- **pre-push**: Runs `npm run sec:semgrep` (Semgrep analysis), `cd src && npm run test:coverage`, and `npm run cdk:run:stack` (CDK synth with cdk-nag validation).

> These hooks enforce QA gates automatically. Ensure kguard, semgrep, and cdk-nag are installed before committing.

### 4. Configure Environment Variables

Edit the env files for your target environments.

**`env/dev.env`** / **`env/test.env`** / **`env/prod.env`** — AWS CDK environment variables:
```bash
STAGE=dev                          # @github-var
ACCOUNT=your-aws-account-id        # @github-var
REGION=us-east-1                   # @github-var
```

**`src/local.env`** — CDK-specific variables for MiniStack development:
```bash
ACCOUNT=000000000000
STAGE=local
REGION=us-east-1
```

> **Execution:** Development and deployment commands run directly on the host. MiniStack runs in Docker via the project's `docker-compose.yml` (see [Docker Development](#docker-development) below).

### 3.1 GitHub Token Convention

When configuring local environment files (e.g. `env/dev.env`, `src/local.env`), use `GH_TOKEN` for your GitHub personal access token:

```bash
GH_TOKEN=ghp_your-personal-access-token
```

Do **not** use `GITHUB_TOKEN` in local environments. The `GITHUB_TOKEN` variable is automatically set by GitHub Actions during workflow runs and is reserved for CI/CD automations. Using it locally can lead to conflicts or unintended token overwrites.

> This applies to any local `.env` file — only GitHub Actions workflows should rely on the built-in `GITHUB_TOKEN` secret.

### Docker Development — Test MiniStack Is Up

Before running any MiniStack-dependent command (deploy, integration tests, or API calls), **test that MiniStack is up** by accessing its health endpoint. Do not proceed until the health check passes:



```bash
# From the host machine
curl -f http://localhost:4566/health

# From inside a project container
curl -f http://localhost.ministack.cloud:4566/health
```

- **Healthy** — `curl` exits `0` → MiniStack is up; proceed with the command.
- **Unreachable** — connection refused or non-zero exit → MiniStack is down. Start it from the project root (`docker compose up -d`), re-run the health check, and see Troubleshooting below if it stays down.

### MiniStack Services

MiniStack emulate follow AWS services:

`s3`, `lambda`, `sqs`, `dynamodb`, `iam`, `sts`, `cloudformation`, `ecr`, `apigateway`, `ssm`, `logs`, `events`, `sns`, `secretsmanager`, `stepfunctions`, `kms`

### Accessing MiniStack

MiniStack is exposed on two different hostnames depending on where the request originates.

#### From inside a project container

Use the `localhost.ministack.cloud` alias (registered via the Docker network):

```bash
# Health check
curl http://localhost.ministack.cloud:4566/health

# Call a deployed API Gateway endpoint
curl http://localhost.ministack.cloud:4566/restapis/<api-id>/prod/_user_request_/<resource>
```

#### From the host machine

The `ministack` service maps container port `4566` to host port `4566`. Use `localhost:4566`:

```bash
# Health check
curl http://localhost:4566/health

# Call a deployed API Gateway endpoint
curl http://localhost:4566/restapis/<api-id>/prod/_user_request_/<resource>
```

> **Tip**: Replace `<api-id>` with the actual API Gateway ID shown in the `cdk deploy` output (e.g. `gojqyak29a`).

## Running Tests

This project uses Jest for testing with coverage reporting.

### Test Configuration

Tests are configured in `src/jest.config.mjs` using a multi-project setup:
- **Test files**: `**/*.test.mjs` pattern
- **Coverage reports**: JSON, LCOV, text, and Clover formats
- **Test environment**: Node.js
- **Transform**: ES modules (`.mjs`) using Babel
- **Projects**: Each stack is a separate Jest project

**Jest Multi-Project Structure:**
```javascript
const configBase = {
    testEnvironment: 'node',
    extensionsToTreatAsEsm: ['.mjs'],
    transform: {},
};

const project = (displayName, props) => ({
    ...configBase,
    displayName,
    testMatch: [`**/${displayName}/**/*.test.mjs`],
    ...props,
});

export default {
    projects: [
        project('archref'), // Add your stack names here
    ],
    coverageReporters: ['json', 'lcov', 'text', 'clover'],
};
```

**Important**: When adding a new stack, update the `projects` array in `src/jest.config.mjs` with the stack name (PascalCase).

### Running Tests

```bash
# Run all tests with coverage
cd src
npm test

# Run tests for specific stack
npm test -- archref

# Run tests with coverage only
npm run test:coverage
```

**Test File Location**: Create test files alongside your code with the `.test.mjs` extension.

**Example test structure (NodeJS Lambda — flat layout):**
```
src/<project>/
├── ArchrefConstructor.mjs
├── ArchrefConstructor.test.mjs    # CDK construct tests
└── lambdas/
    └── createUser/                # camelCase Lambda folder
        ├── createUser.mjs         # handler
        ├── createUser.test.mjs    # unit tests
        ├── createUserValidator.mjs
        └── createUser.zip         # build artifact (gitignored)
```

Lambdas follow a **flat structure** — each Lambda folder contains its handler `.mjs`, validator, tests, and build artifact at the top level. No nested subdirectories unless the Lambda complexity warrants it.

See `wiki/agents/skills/lambda-nodejs.skill.md` for the full specification.

**For AI Agents**: Before creating tests, verify Jest is configured in `src/jest.config.mjs`. Test files must use `.test.mjs` extension and be in the appropriate directory. Run tests after making changes to verify functionality. For Go lambdas in `archref-go`, run Go tests directly on the host — see the archref-go section above.

## Lambda Layers & Commons Package

This project includes a **commons lambda layer** with shared packages to reduce Lambda deployment size and improve cold start times.

### Commons Layer Configuration

**SSM Parameter**: `/lambda-layers/${STAGE}-commonsLambdaLayer/arn`

The commons layer ARN is stored in AWS Systems Manager Parameter Store. Always reference it dynamically:

```javascript
import { StringParameter } from 'aws-cdk-lib/aws-ssm';
import * as lambda from 'aws-cdk-lib/aws-lambda';

const commonsLayer = lambda.LayerVersion.fromLayerVersionArn(
    this.stack,
    `${this.name}CommonsLayer`,
    StringParameter.valueForStringParameter(
        this.stack,
        `/lambda-layers/${process.env.STAGE}-commonsLambdaLayer/arn`
    )
);
```

### Available Packages in Commons Layer

| Package | Version | Purpose |
|---------|---------|----------|
| `bcryptjs` | ^3.0.2 | Password hashing |
| `csv` | ^6.3.10 | CSV file parsing |
| `csv-parse` | ^5.5.6 | CSV parsing utilities |
| `joi` | ^17.13.3 | Data validation |
| `jsonwebtoken` | ^9.0.2 | JWT token handling |
| `uuid` | ^10.0.0 | UUID generation |

**Best Practice**: Always use the commons layer when your Lambda needs these packages instead of bundling them individually.

## AWS Cognito Setup

### User Pool Configuration

1. Create a Cognito User Pool via AWS Console or CDK (see `CognitoConstructor.mjs`)
2. Configure app client with:
   - Enable username/password authentication (USER_SRP_AUTH)
   - Configure password policies (min 12 chars, mixed case, digits, symbols)
   - Set up groups as needed (e.g., Admins, Doctors, per clinic, per role)
3. Create users via AWS CLI or Console

**Important Notes**:
- The `signInAliases` property cannot be modified after User Pool creation
- To change sign-in configuration, the User Pool must be manually deleted and recreated
- Use `CognitoConstructor.mjs` from the template for automated user pool creation

### Sample User Creation, Confirm User and Set Password

```bash
# Create a new Cognito user
aws cognito-idp admin-create-user \
    --user-pool-id us-east-1_lXIoW24pH \
    --username doctor@clinic.com \
    --user-attributes Name=email,Value=doctor@clinic.com \
    --message-action SUPPRESS \
    --region us-east-1

# Confirm user sign-up
aws cognito-idp admin-confirm-sign-up \
    --user-pool-id us-east-1_lXIoW24pH \
    --username doctor@clinic.com \
    --region us-east-1

# Set permanent password
# Use this if you create the user using AWS User Manager and want to change user status
aws cognito-idp admin-set-user-password \
    --user-pool-id us-east-1_lXIoW24pH \
    --username doctor@clinic.com \
    --password 'SecurePassword@12345' \
    --permanent \
    --region us-east-1
```

**For AI Agents**: Replace `us-east-1_lXIoW24pH` with the actual User Pool ID from your deployment. These commands create a user, confirm their account, and set a permanent password without requiring email verification.

## Security Considerations

### API Security
1. **CORS**: Currently set to `*` for all origins - **update in production** to specific domains
2. **Authentication**: Use Cognito User Pools with `CognitoUserPoolsAuthorizer` for protected endpoints
3. **Authorization**: Implement group-based access control (e.g., Admins, Doctors)
4. **HTTPS**: All API endpoints use HTTPS by default (enforced by API Gateway)

### Data Protection
5. **Secrets Management**: Store API keys and sensitive data in AWS Secrets Manager
6. **Encryption at Rest**: Default AWS encryption for DynamoDB, S3, and Secrets Manager
7. **Data Retention**: DynamoDB and S3 configured with RETAIN policy on stack deletion
8. **Access Control**: Use IAM roles with least privilege for Lambda execution

### Environment Security
9. **Environment Variables**: Never commit `.env` files to version control
10. **AWS Credentials**: Use IAM roles; avoid hardcoding credentials
11. **Dependencies**: Run `npm audit fix` regularly to patch vulnerabilities
12. **Docker**: Don't expose unnecessary ports or volumes in containers

### Best Practices for Production
- Enable AWS CloudTrail for API auditing
- Configure AWS WAF for API Gateway protection
- Use AWS Secrets Manager rotation for API keys
- Implement rate limiting on API endpoints
- Enable CloudWatch alarms for security events
- Use VPC for Lambda functions handling sensitive data

## Creating Your Own Stack

To create a new stack based on the `archref` sample:

1. **Copy the sample stack directory:**
   ```bash
   cp -r src/archref src/yourstack
   ```

2. **Rename files:**
   ```bash
   cd src/yourstack
   mv ArchrefConstructor.mjs YourstackConstructor.mjs
   mv ArchrefStack.mjs YourstackStack.mjs
   mv ArchrefValidator.mjs YourstackValidator.mjs
   ```

3. **Update imports and class names** in all files:
   - Change `Archref` → `Yourstack`
   - Change `archref` (lowercase) → `yourstack` in workdir and name props
   - Update file paths in imports
   - Update constructor names and properties

4. **Export your stack** in `src/stacks.mjs`:
   ```javascript
   import Yourstack from './yourstack/YourstackStack.mjs';
   
   export {
       Yourstack,
   };
   ```

5. **Update** `src/main.mjs`:
   ```javascript
   import { Yourstack } from './stacks.mjs';
   
   new Yourstack({ scope: stage, props: stage.env });
   ```

6. **Update test configuration** in `src/jest.config.mjs`:
   ```javascript
   export default {
       projects: [
           project('yourstack'),
       ],
       // ... rest of config
   };
   ```

**For AI Agents**: When creating a new stack, ensure all references are updated consistently. The pattern follows: `{Name}Constructor.mjs` (Construct), `{Name}Stack.mjs` (Stack definition), `{Name}Validator.mjs` (Joi schemas).

## archref-go Stack (Go Lambdas)

The `archref-go` stack is a variant of the `archref` stack with Lambda functions implemented in **Go** while CDK infrastructure remains in Node.js. It uses the `PROVIDED_AL2023` runtime with compiled Go binaries.

### Prerequisites

- **Go 1.24** (Lambdas compile on the host to a `bootstrap` binary)

### Project Structure

```
src/archref-go/
├── ArchrefGoStack.mjs              # CDK stack definition (Node.js)
├── ArchrefGoConstructor.mjs        # CDK construct (Node.js)
├── ArchrefGoConstructor.test.mjs   # CDK constructor tests (Jest)
├── ArchrefGoValidator.mjs          # CDK validation schemas
└── lambdas/
    ├── go.mod                      # Go module definition
    ├── go.sum                      # Go dependency checksums
    ├── Makefile                    # Build, test, coverage targets
    ├── shared/                     # Shared response utilities
    ├── archrefGo/                  # GET /archref-go (public)
    ├── createUserGo/               # POST /users (Cognito auth)
    ├── disableUserGo/              # PUT /users/{userId}/disable (Cognito auth)
    ├── loginUserGo/                # POST /login (no auth)
    ├── privateEndpointGo/          # GET /private (Cognito auth)
    ├── resetPasswordGo/            # POST /users/{userId}/reset-password (Cognito auth)
    └── updateUserGo/               # PUT /users/{userId}
```

### Key Differences from `archref`

| Aspect | `archref` (Node.js) | `archref-go` (Go) |
|---|---|---|
| Lambda runtime | `NODEJS_24_X` (highest available) | `PROVIDED_AL2023` |
| CDK construct | Raw CDK v2 `NodejsFunction` | Raw CDK v2 `Function` with `PROVIDED_AL2023` runtime |
| Handler entry | `.mjs` files | Compiled `bootstrap` binary |
| Validation | Joi schemas | Go struct validators |
| Lambda tests | Jest | Go `testing` package |
| CDK tests | Jest | Jest |

### Building Go Lambdas

Build on the host (Go 1.24 required):

```bash
# Build all lambdas
cd src/archref-go/lambdas && make build

# Clean compiled binaries
cd src/archref-go/lambdas && make clean
```

### Running Go Tests

On the host:

```bash
# Run all Go tests with coverage
cd src/archref-go/lambdas && make test

# Quick coverage check
cd src/archref-go/lambdas && go test -tags unittest -cover ./...
```

### Running CDK Tests

```bash
# Run CDK constructor tests (from src/ directory)
cd src && npm test -- --testPathPattern="archref-go"
```

### Go Lambda Folder Convention

Each Go Lambda keeps handler, validation, and tests alongside each other in the Lambda directory:

```
src/archref-go/lambdas/createUserGo/
├── main.go                          — handler entry point + package-level client var
├── create_user_validator.go         — struct-based input validation
├── main_test.go                     — unit tests (mock injection)
└── cmd.go                           — main() with `//go:build !unittest` (excluded from coverage)
```

See `wiki/agents/skills/lambda-go.skill.md` for the full specification.

### Adding New Go Lambdas

1. Create a new directory under `src/archref-go/lambdas/`
2. Add `main.go` with handler function and `cmd.go` with `//go:build !unittest` + `main()`
3. Add `main_test.go` with tests
4. Register the Lambda in `src/archref-go/archrefGoConstructor.mjs` using the `goLambda()` helper
5. Add API Gateway endpoint integration in the constructor

## Development Workflow

### Local Development

**Step-by-step workflow:**

1. **Make changes** to your stack code in `src/<project>/`

2. **Fix linting issues**:
   ```bash
   npm run sec:lint:fix
   ```

3. **Run tests** to verify functionality:
   ```bash
   cd src
   npm test
   ```

4. **Build and validate** your CDK stack (dry-run):
   ```bash
   cd src
   npm run cdk:run:stack
   ```

5. **Test MiniStack is up** by accessing the health endpoint (do not deploy if it fails):
   ```bash
   curl -f http://localhost:4566/health
   ```

6. **Deploy to MiniStack**:
   ```bash
   cd src
   cdk-local deploy --require-approval never
   ```

### Deployment (CI/CD)

Deployments are managed through GitHub Actions. Initialize and use `.github/workflows/deploy.yml.template` to create `.github/workflows/deploy.yml` for your project.

**Manual deployment:**
```bash
cd src

# Synthesize CDK stack
node main.mjs

# Deploy to AWS
npx cdk deploy "MainStage-$STAGE/*" --require-approval never --outputs-file cdk-outputs.json
```

**Advanced deployment options (inside container):**
```bash
# Deploy with specific AWS profile
npx cdk deploy --profile your-aws-profile

# Deploy all stacks
npx cdk deploy --all

# Deploy with auto-approval (CI/CD)
npx cdk deploy --require-approval never

# Deploy specific stack
npx cdk deploy "MainStage-dev/*"

# Deploy with outputs to file
npx cdk deploy --outputs-file cdk-outputs.json
```

**First-time AWS account setup:**
```bash
# Bootstrap CDK in your AWS account (required once per account/region)
npx cdk bootstrap aws://ACCOUNT-ID/REGION

# Example:
npx cdk bootstrap aws://123456789012/us-east-1
```

**Rollback/cleanup:**
```bash
# Remove stack from AWS
npx cdk destroy

# Remove all stacks
npx cdk destroy --all
```

**For AI Agents**: 
- Always run `npm run sec:lint:fix` from project root and tests from `src/` before deployment
- Use `npm run cdk:run:stack` for a dry-run synth with cdk-nag validation before deploying
- Ensure environment variables in `env/` and `src/local.env` files are correctly set
- For production deployments, use `npm run node:build:prod` to exclude dev dependencies
- Check that the correct AWS profile is active if using multiple accounts

## Available NPM Scripts

### From Project Root (`./package.json`)

```bash
npm run buildbox-cdk:up     # Start buildbox-cdk container (delegates to ../buildbox-cdk)
npm run buildbox-cdk:fish   # Open a fish shell inside buildbox-cdk container
npm run sec:lint:fix        # Auto-fix ESLint issues (repo-wide, includes package.json)
npm run sec:format:fix      # Auto-format with Prettier (repo-wide)
npm run sec:kguard          # Security SAST scan (secrets, banned files)
npm run sec:semgrep         # Semgrep code pattern & security analysis
npm run prepare             # Husky setup
npm run wiki:pull           # Pull wiki subtree updates
npm run wiki:add            # Add wiki subtree
```

### From `src/` Directory (`./src/package.json`)

**Testing:**
```bash
npm test                # Run all Jest tests with coverage and verbose output
npm run test:coverage   # Run Jest tests with coverage only
```

**Linting & Formatting:**
```bash
npm run lint            # Check code for ESLint errors
npm run format          # Check Prettier formatting
```

**Build & Dependency Management:**
```bash
npm run node:build:dev      # Install all dependencies (including dev) + audit fix
npm run node:build:prod     # Install production dependencies only + audit fix
npm run node:clean          # Remove node_modules and package-lock.json
```

**QA Gates (run before every delivery):**
```bash
npm run qa:node     # ESLint + Prettier + Jest with coverage (≥ 90% required)
npm run qa:go       # go:vet + go:lint + go:test + go:sec + go:vuln
npm audit           # Dependency security audit
```

**CDK Stack Operations:**
```bash
npm run cdk:run:stack             # Run main.mjs with local.env + cdk-nag validation
```

**Go Lambda Operations:**
```bash
npm run go:lint     # Run golangci-lint on Go lambdas
npm run go:lint:fix # Auto-fix Go lint issues
npm run go:test     # Run Go tests with coverage
npm run go:sec      # Run gosec security scan
npm run go:vuln     # Run govulncheck vulnerability check
npm run go:build    # Build Go Lambda binaries via Makefile
npm run go:vet      # Run go vet on Go lambdas
```

**AWS CDK CLI Commands** (run from the `src/` directory):
```bash
cdk synth               # Synthesize CloudFormation template
cdk deploy              # Deploy stack to AWS
cdk deploy --all        # Deploy all stacks
cdk diff                # Show deployment differences
cdk destroy             # Remove stack from AWS
cdk bootstrap           # Bootstrap CDK in AWS account (first-time setup)
cdk ls                  # List all stacks in the app
```

**For AI Agents**: Always run commands from the correct directory. Root-level scripts handle wiki operations and auto-fixes (`lint:fix`, `format:fix`), while `src/` scripts handle development, testing, and deployment.

## Scripts

Utility scripts live in `src/scripts/`.

### `archref-test.mjs` — API request test & validation script

A generic script for calling API endpoints and validating the response using Joi.

**Setup:**
```bash
# Copy the env template and fill in your values
cp src/scripts/archref-test.env.template src/scripts/archref-test.env
```

**`archref-test.env` keys:**

| Key | Required | Description |
|---|---|---|
| `BASE_URL` | Yes | API base URL, e.g. `http://localhost:4566` |
| `API_ID` | No | MiniStack API Gateway ID (enables `/_aws/execute-api/` routing) |
| `STAGE` | No | API stage name (default: `local`) |
| `TOKEN` | No | Bearer token for authenticated endpoints |
| `OUTPUT_FILE` | No | Output file path (default: `archref-test.out`) |

**Usage:**
```bash
# Show help
node src/scripts/archref-test.mjs -h

# Test the public health endpoint
node src/scripts/archref-test.mjs \
  --envFile src/scripts/archref-test.env \
  --method GET --path /archref

# Login (unauthenticated)
node src/scripts/archref-test.mjs \
  --envFile src/scripts/archref-test.env \
  --method POST --path /login \
  --body.username admin@example.com --body.password MyPass123!

# Create a user (add TOKEN= to archref-test.env first)
node src/scripts/archref-test.mjs \
  --envFile src/scripts/archref-test.env \
  --method POST --path /users \
  --body.name "Test User" --body.email test@example.com

# Load base args from a JSON file and add session overrides
node src/scripts/archref-test.mjs \
  -j src/scripts/base-args.json \
  --method GET --path /private
```

Results (request, response, validation, errors) are written to the configured `.out` file.

### `s3-force-path-style.cjs` — S3 path-style preload

A Node.js preload module that forces `@aws-sdk/client-s3` to use path-style endpoints. Required for CDK asset publishing against MiniStack. Loaded via `NODE_OPTIONS=--require /usr/dev/bin/project/src/scripts/s3-force-path-style.cjs` in `src/local.env`.

## Troubleshooting

### Common Issues

**Issue**: `npm ERR! code ENOENT` when running npm scripts
- **Cause**: Running npm from wrong directory
- **Solution**: Ensure you're in the project root or `src/` directory as appropriate
- **Command**: Check with `pwd` (Linux/Mac) or `cd` (Windows)

**Issue**: MiniStack not reachable
- **Cause**: Docker not running or the `ministack` container not started
- **Test**: `curl -f http://localhost:4566/health` — a response means MiniStack is up; a connection failure means it is down
- **Solution**: 
  1. Test that MiniStack is up: `curl -f http://localhost:4566/health`
  2. If the health check fails, ensure Docker Desktop is running
  3. Verify the `ministack` container is running: `docker ps`
  4. Start it from the project root: `docker compose up -d`, then re-run the health check
  5. Check container name conflicts: `docker ps -a`
  6. See [`ministack-deploy.skill.md`](../skills/ministack-deploy.skill.md) for MiniStack setup details

**Issue**: CDK deployment fails with permission errors
- **Cause**: AWS credentials not configured or insufficient permissions
- **Solution**: 
  1. Run `aws configure` to set credentials
  2. Verify IAM permissions for CloudFormation, Lambda, API Gateway
  3. Bootstrap CDK: `cdk bootstrap aws://ACCOUNT-ID/REGION`

**Issue**: `npm run node:build:prod` fails
- **Cause**: Dependency conflicts or missing peer dependencies
- **Solution**:
  1. Clean dependencies: `npm run node:clean`
  2. Reinstall: `npm run node:build:dev`
  3. Check for peer dependency warnings
  4. Update package versions if needed

**Issue**: Lambda packaging fails
- **Cause**: Missing 7zip or compression tool
- **Solution**: Install compression tools:
  - Mac: `brew install p7zip`
  - Linux: `sudo apt-get install p7zip-full`
  - Windows: Install 7-Zip from https://www.7-zip.org/

**Issue**: Tests not found or failing
- **Cause**: Test files not matching pattern or Jest config incorrect
- **Solution**: 
  1. Ensure test files end with `.test.mjs`
  2. Verify stack name in `jest.config.mjs` projects array
  3. Check test file location matches stack directory
  4. Run with verbose: `npm test -- --verbose`

**Issue**: "Cannot find module" errors in Lambda
- **Cause**: Missing dependencies or incorrect import paths
- **Solution**:
  1. Check if package is in commons layer
  2. Verify relative import paths are correct
  3. Ensure dependencies are in package.json
  4. For commons layer packages, verify layer is attached

**Issue**: ESLint errors after code changes
- **Cause**: Code doesn't meet style guidelines
- **Solution**: Run `npm run sec:lint:fix` from project root to auto-fix most issues

**Issue**: CDK diff shows unexpected changes
- **Cause**: Environment variables changed or resource naming conflicts
- **Solution**:
  1. Check `.env` files for changes
  2. Verify `STAGE` variable is consistent
  3. Review resource naming patterns
  4. Use `cdk synth` to inspect CloudFormation template

**For AI Agents**: Check error messages for file paths and working directories. Most issues relate to running commands from the wrong directory or missing environment configuration. Always verify the current directory before executing commands.

## Prompt Templates for AI Agents

This project includes prompt templates that guide AI coding agents to generate consistent, production-ready CDK stacks. Templates are located in `prompts/templates/`.

### Available Templates

| # | Template | Runtime | Components |
|---|---|---|---|
| 1 | `template-1-simple-hello-stack.md` | Node.js | RestApi + single Lambda (public endpoint) |
| 2 | `template-2-advanced-robot-stack.md` | Node.js | RestApi + Cognito + Secrets + LambdaLayer + CORS |
| 3 | `template-3-medical-prescreening-stack.md` | Node.js | RestApi + Cognito + DynamoDB + S3 + Secret + Domain |
| 4 | `template-4-simple-hello-go-stack.md` | Go | RestApi + single Go Lambda (public endpoint) |
| 5 | `template-5-advanced-go-cognito-stack.md` | Go | RestApi + Cognito + Go Lambdas (user CRUD, login, private) |

### Supporting Prompt Files

| File | Purpose |
|---|---|
| `prompts/reference-implementation-notes.md` | Implementation caveats, patterns, and QA checklist |
| `prompts/templates/reusable-implementation-prompt-template.md` | Reusable prompt template for custom stacks |
| `prompts/templates/implementation-plan-template.md` | Iteration plan template for feature development |
| `prompts/cdk-template-loader.instructions.md` | Template selection and loading rules |
| `prompts/TODO-context-budget.md` | Context management checklist |

### Template Selection Rules

- **Node.js Lambdas**: Use templates 1–3 based on complexity.
- **Go Lambdas**: Use templates 4–5 based on complexity.
- When the user specifies Go as the runtime, prefer Go templates.
- When the runtime is unspecified, default to Node.js templates.
- Load only one template at a time unless merging is explicitly requested.

## Best Practices

### For Humans
- Initialize `.github/workflows/deploy.yml` from template before first CI run
- Keep environment files (`.env`) out of version control
- Use meaningful stack names that reflect their purpose
- Write tests for all Lambda functions
- Document API endpoints and their purposes
- Ensure Docker is running when MiniStack local emulation is needed
- Create an epic (using [`epic-init-project.template.md`](../../kb/templates/epic-init-project.template.md)) when initializing a new project

### For AI Agents
- Verify file existence before operations (read before write)
- Check current working directory before running commands
- Validate environment variables are set before deployment
- Use absolute paths when possible to avoid path resolution issues
- Follow the established naming conventions: `{name}Constructor.mjs`, `{Name}Stack.mjs`, `{Name}Validator.mjs`
- Always check for imports when renaming or moving files
- Ensure test files match the `*.test.mjs` pattern
- Verify Docker is running before container commands
- Run Go builds and CDK deployments directly on the host via npm scripts and Makefiles
- Initialize `deploy.yml` from template before setting up CI/CD

## Project Dependencies

**Core Dependencies:**
- `aws-cdk-lib` - AWS CDK framework
- `constructs` - CDK constructs library
- `@aws-sdk/*` - AWS SDK clients (Cognito, DynamoDB, S3, Secrets Manager, SQS)
- `joi` - Data validation
- `axios` - HTTP client
- `chalk` - Terminal styling (scripts)

**Dev Dependencies:**
- `jest` - Testing framework
- `babel` - JavaScript transpiler
- `eslint` - Code linting
- `prettier` - Code formatting
- `husky` + `lint-staged` - Git hooks
- `sinon` - Test mocking
- `aws-sdk-client-mock` - AWS SDK mock for tests
- `eslint-plugin-awscdk` - CDK-specific lint rules

**For AI Agents**: Application dependencies are defined in `src/package.json`; repo-level tooling dependencies (ESLint/Prettier/Husky) are in root `package.json`. Run `cd src && npm run node:build:dev` after cloning to install project dependencies.

## Security Considerations

1. **Environment Variables**: Never commit `.env` files to version control
2. **AWS Credentials**: Use IAM roles with least privilege; store AWS keys in `env/cdk-deploy.env` (gitignored)
3. **Secrets**: Store sensitive data in AWS Secrets Manager
4. **API Security**: Implement authentication/authorization for APIs
5. **Container Security**: Only the `ministack` Docker service runs locally — builds and deployments stay on the host
6. **Dependencies**: Regularly update packages for security patches
7. **GitHub Secrets**: Use GitHub Environments for CI/CD secrets — never hardcode tokens in workflows

## License

ISC - See package.json for details

## Author

Natan Bueno

---

**Template Version**: 2.2  
**Last Updated**: June 2026  
**Minimum Node Version**: 24.x  
**Go Version**: 1.24


---

## 3. Wiki & Agent Knowledge

This project follows the **Wiki AI** knowledge management standard.

| Rule | Skill Reference |
|---|---|
| **Wiki Usage** | Consult [`wiki-usage.skill.md`](./wiki-usage.skill.md) for navigation, writing rules, and session workflow. |
| **Best Practices** | Consult [`dev-bestpractices.skill.md`](./dev-bestpractices.skill.md) for universal coding standards. |
| **Project Standards** | Consult [`devops-reference-implementation-notes.skill.md`](./devops-reference-implementation-notes.skill.md) for CDK naming and infra patterns. |
| **Init Epic Template** | Use [`epic-init-project.template.md`](../../kb/templates/epic-init-project.template.md) when creating a project initialization epic. |

### 3.1 Scripting Rules
- **Always use Node.js** (`.mjs` or `.cjs`) for project scripts (updates, utilities, API calls).
- **Never use Python** — the project runtime is Node.js 24.x.
- Scripts must live in `src/scripts/` and use ES Module syntax (`import`/`export`).

### 3.2 Commit Messages
Use the following format for wiki-related changes:
```
wiki: <type> <short description>
```
Types: `add` | `update` | `fix` | `move` | `delete`
