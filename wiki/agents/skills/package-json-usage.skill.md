# package.json Scripts Usage Guide Skill

Quick reference for `npm` scripts in both manifests:
- project root `package.json`
- `src/package.json`

All scripts run directly on the host — no container required (if it is not possible, ask to user where run it).

> **Full script reference:** See [`archref-2_0.skill.md`](../skills/archref-2_0.skill.md) § "Available NPM Scripts" for the complete list with descriptions.

Run scripts from the correct directory:
```bash
# root scripts
npm run <script>
# src scripts
cd src && npm run <script>
```

---

## 3. All Scripts Reference

| Script | Command | Run From | When to Use | Language |
|---|---|---|---|---|
| `buildbox-cdk:up` | start shared build container | root | Debug with user | DevOps |
| `buildbox-cdk:fish` | open shell in build container | root | Debug with user | DevOps |
| `sec:lint:fix` | `eslint --config eslint.config.mjs --fix **/*.{js,cjs,mjs} **/package.json` | root | Auto-fix lint issues (includes package.json) | NodeJS |
| `sec:format:fix` | `prettier --write .` | root | Auto-format repository | NodeJS |
| `lint` | `eslint .` | src | Check JS/MJS for lint errors | NodeJS |
| `format` | `prettier --check ...` | src | Verify code formatting | NodeJS |
| `test` | `jest --coverage --verbose` | src | Run all tests with coverage | NodeJS |
| `test:coverage` | `jest --coverage` | src | Run tests and emit coverage report | NodeJS |
| `go:vet` | `go vet ./...` | src | Static analysis of Go code | Go |
| `go:lint` | `golangci-lint run ./...` | src | Go linting | Go |
| `go:lint:fix` | `golangci-lint run --fix ./...` | src | Auto-fix Go lint issues | Go |
| `go:test` | `go test -tags unittest -cover ./...` | src | Run Go unit tests with coverage | Go |
| `go:sec` | `gosec ./...` | src | Go security scan | Go |
| `go:vuln` | `govulncheck ./...` | src | Go vulnerability check | Go |
| `go:build` | `make build` | src | Compile Go Lambdas to `bootstrap` | Go |
| `qa:node` | `lint + format + test:coverage` | src | Full NodeJS QA gate | NodeJS |
| `qa:go` | `go:vet + go:lint + go:test + go:sec + go:vuln` | src | Full Go QA gate | Go |
| `node:build:dev` | `npm i + audit fix` | src | Install deps for dev | NodeJS |
| `node:build:prod` | `npm i --omit=dev` | src | Install deps for production | NodeJS |
| `node:clean` | `rm -rf node_modules` | src | Clean node_modules | NodeJS |
| `cdk:run:stack` | `node --env-file=../local.env ./main.mjs` | src | CDK local synth with cdk-nag validation | CDK |
| `sec:kguard` | `npx kguard scan --fix` | root | Security scan (SAST) with auto-fix | Security |
| `sec:semgrep` | `semgrep --config=p/default --config=p/nodejs --config=p/javascript --config=p/golang --config=p/comment . --json > .qaresult/semgrep-results.json 2>.qaresult/semgrep-stderr.log \|\| true` | root | Code pattern & security scanning (Semgrep) | Security |

---

## 4. QA Gate Scripts in Detail

### `npm run qa:node` — Run before every NodeJS delivery
Composed of:
1. `npm run lint` — ESLint check
2. `npm run format` — Prettier check
3. `npm run test:coverage` — Jest with coverage (≥ 90% required)

```bash
cd src && npm run qa:node
```

### `npm run qa:go` — Run before every Go delivery
Composed of:
1. `npm run go:vet` — Go static analysis
2. `npm run go:lint` — golangci-lint
3. `npm run go:test` — unit tests with coverage (≥ 90% required)
4. `npm run go:sec` — gosec security scan
5. `npm run go:vuln` — govulncheck

```bash
cd src && npm run qa:go
```

### `npm audit` — Run before every delivery
Checks NodeJS dependencies for known vulnerabilities.

```bash
npm audit
```

### `npm run cdk:run:stack` — Run after infrastructure changes
CDK local synth with cdk-nag validation from `src/`. Must exit 0 with no warnings or errors. Uses `--env-file=../env/local.env`.

### `npm run sec:kguard` — Run security scan (SAST) before every delivery
Scans codebase for secrets, banned files, and security issues. Auto-fixes when possible.

### `npm run sec:semgrep` — Run Semgrep analysis
Scans codebase for code pattern violations and security issues using multiple config packs.

---

## 5. Test Scripts and Scope

| Script | Scope |
|---|---|
| `npm test` | All tests (NodeJS CDK + Go) with coverage |
| `npm run test:coverage` | Same as `npm test`; explicit coverage output |
| `npm run go:test` | Go unit tests only (from `archref-go/lambdas`) |
| `npm run cdk:run:stack` | CDK synth with cdk-nag validation (runs from `src/` with `--env-file=../env/local.env`) |

To run a single Jest project:
```bash
cd src && npx jest --testPathPattern=archref
```

---

## 6. Deploy Scripts and Environments

| Script | Target | Notes |
|---|---|---|
| `npx cdk deploy --all` | MiniStack or AWS | Run from `src/` inside container with the target env loaded |
| `npx cdk diff` | Any target stage | Review changes before deploy |
| `npx cdk destroy --all` | Cleanup | Remove deployed stacks |

---

## 7. Execution Order for Full Delivery

Run in this order for a complete feature delivery:

```
1. npm run go:build           # if Go code changed
2. npm run qa:node            # if NodeJS/CDK code changed
3. npm run qa:go              # if Go code changed
4. npm audit                  # always
5. npm run cdk:run:stack            # always after CDK changes (synthesizes with cdk-nag validation)
6. npx cdk deploy --all       # validate in MiniStack/AWS target
```

---

## 8. Common Mistakes

1. **Running scripts from the wrong directory** — Root scripts must run from the project root and `src/` scripts from `src/`. Running them from the wrong directory fails with path resolution errors.

2. **Skipping `npm run cdk:run:stack`** — Every infrastructure change must pass CDK synthesis with cdk-nag validation before deployment. Skipping this step leads to failed deploys with cryptic CloudFormation errors.

3. **Running deploy before `npm run go:build`** — Go Lambdas need the `bootstrap` binary compiled first. The deploy packages the binary; if it is missing or stale, the Lambda silently fails.

4. **Skipping `npm audit`** — A vulnerability in a dependency can block a production deploy. Run audit before every delivery.

5. **Skipping `npm run sec:kguard` and `npm run sec:semgrep`** — Security scanning is enforced by the pre-commit hook. Ensure kguard and semgrep pass before committing.

6. **Running deploy without passing all QA gates** — Always run `qa:node`, `qa:go`, `npm audit`, `cdk:run:stack`, and security scans before deploying to production.
