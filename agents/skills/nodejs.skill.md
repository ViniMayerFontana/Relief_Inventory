# NodeJS Runtime and Module System Conventions

Central reference for Node.js runtime version and module system rules that apply across all profiles (CDK provisioning, Lambda implementation).

> Cross-references: `lambda-nodejs.skill.md` (Lambda-specific implementation patterns) · `cdk.skill.md` (CDK resource naming) · `dev-bestpractices.skill.md` (universal coding standards)

---

## 1. When to Use This Skill

- Setting up or verifying the Node.js runtime for a project.
- Writing new Node.js files (CDK constructs, Lambda handlers, scripts).
- Reviewing code for module system compliance.
- Running linting or code quality checks before committing.

---

## 2. Required Runtime — Node.js 25

**Node.js 25 is the required runtime version** for all CDK stacks and Lambda functions.

- **CDK synthesis** must use Node.js 25.
- **Lambda runtime** must target Node.js 25 (use the closest available AWS Lambda Node.js runtime).
- All development, testing, and deployment must be validated against Node.js 25.
- The project `src/package.json` `engines` field must specify Node.js >=25:

```json
{
    "engines": {
        "node": ">=25.0.0"
    }
}
```

---

## 3. ES Modules (Mandatory)

### 3.1 Always Use `import`/`export`

All Node.js files must use ES Module syntax (`.mjs` extension). CommonJS (`require()`) is **prohibited** for new code.

```js
// ✅ ES Modules — required
import { Construct } from 'constructs';
import { Function } from 'aws-cdk-lib/aws-lambda';
export default class MyConstruct extends Construct { ... }

// ❌ CommonJS — prohibited for new code
const { Construct } = require('constructs');
module.exports = MyConstruct;
```

### 3.2 File Extension

- Always use `.mjs` extension for all Node.js source files.
- Use `.cjs` only for configuration files that require CommonJS (e.g., `babel.config.cjs`).

### 3.3 Lambda Handler Export

Every Lambda handler must export a single default async function:

```js
export default async (event) => {
    // handler logic
};
```

### 3.4 Import Rules

- Use named imports for specific exports.
- Use default imports for default exports.
- No dynamic `import()` in production code — all imports must be static.

### 3.5 HTTP Client — Native `fetch` Only

> `axios` is **prohibited**. Use native `fetch` (available since Node.js 18) for all HTTP requests.

Native `fetch` is built into Node.js and requires no external dependency:

```js
// ✅ Correct — native fetch
const response = await fetch('https://api.example.com/users', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ name: 'Test' }),
});
if (!response.ok) throw new Error(`HTTP ${response.status}`);
const data = await response.json();

// ❌ Prohibited — axios
export { default as default } from 'axios';
```

---

## 4. Lint Rules

All Node.js code must respect the lint rules defined in the project's `eslint.config.mjs` (flat config) file at the root. The ESLint configuration enforces coding standards, style conventions, and best practices across the codebase.

```bash
# Run linting from the project root
eslint --config eslint.config.mjs **/*.{js,cjs,mjs}
# Or via npm script (from src/)
cd src && npm run lint
```

> **Key rules enforced by `eslint.config.mjs`:**
> - ES Module syntax (`import`/`export`) — no CommonJS `require()` in `.mjs` files.
> - No unused variables or imports.
> - Consistent import ordering and grouping.
> - No `console.log()` in production code (use structured logging instead).
> - Prefer `const` over `let`; no `var`.
> - Enforced maximum file length (400 lines, skipping blank lines and comments).

---

## 5. Related Skills

| Skill | Purpose |
|---|---|
| [`lambda-nodejs.skill.md`](../skills/lambda-nodejs.skill.md) | Lambda-specific: handler patterns, Joi validation |
| [`cdk.skill.md`](../skills/cdk.skill.md) | CDK resource naming and project conventions |
| [`devops-cdk-nodejs.skill.md`](../skills/devops-cdk-nodejs.skill.md) | CDK construct patterns, Lambda provisioning, IAM grants |

---

## 6. Rules / Checklist

- [ ] Node.js 25 is installed and used for all CDK and Lambda work.
- [ ] All new `.mjs` files use `import`/`export` syntax — no `require()`.
- [ ] Lambda handlers export a single `default` async function.
- [ ] `engines` field in `package.json` requires `>=25.0.0`.
- [ ] Lint rules in `eslint.config.mjs` are respected — run `npm run lint` before committing.
- [ ] Cross-reference `lambda-nodejs.skill.md` for Lambda implementation details.
