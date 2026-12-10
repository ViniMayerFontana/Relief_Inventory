---
id: EP-NNN
title: Inicializar <project-name>
status: backlog
features: []
created: YYYY-MM-DD
updated: YYYY-MM-DD
---

# Description

Initialize a new AWS CDK project based on the **ArchRef 2.0** template — including stack renaming, CI/CD setup, env configuration, and buildbox-cdk container integration.

## Project Configuration

| Property | Value |
|---|---|
| Human-readable name | `Project Name` |
| Kebab-case name | `<project-name>` |
| Lambda runtime (select ≥ 1) | [ ] Go / [ ] Node.js |

## Variables

| Variable | Default | Source |
|---|---|---|
| `STAGE` | `dev` | `@github-var` |
| `ACCOUNT` | — | `@github-var` |
| `REGION` | `us-east-1` | `@github-var` |
| `HOSTED_ZONE_ID` | — | `@github-var` |
| `DOMAIN_ZONE_NAME` | — | `@github-var` |
| `DEEPSEEK_BASE_URL` | `https://api.deepseek.com` | `@github-var` |
| `DEEPSEEK_MODEL` | `deepseek-chat` | `@github-var` |

# Goals

- [ ] Rename or remove sample stacks to match `<project-name>` and the selected runtime(s)
- [ ] Initialize `.github/workflows/deploy.yml` from template and configure GitHub Environments (`dev`, `test`, `prod`)
- [ ] Set up environment files (`dev.env`, `test.env`, `prod.env`, `local.env`) with correct account/region values
- [ ] Verify `cdk synth` passes and `npm test` achieves ≥ 90 % coverage

# Features

Add rows as child features are created.

| Feature ID | Title | Status | Assignee |
|---|---|---|---|
| FT-NNN | Feature title | backlog | <profile> |

# File Change Manifest

| File | Action |
|---|---|
| `.github/workflows/deploy.yml.template` | Rename → `.github/workflows/deploy.yml`; replace `archref` with `<project-name>`; map vars/secrets per [Variables](#variables) |
| `package.json` (root) | Update `name` to `<project-name>` |
| `src/package.json` | Update `name` to `<project-name>` |
| `src/jest.config.mjs` | Replace `archref` → `<project-name>` in projects array |
| `src/main.mjs` | Update imports to reference renamed stacks |
| `src/archref/` | Rename → `src/<project-name>/` (delete if Node.js not selected) |
| `src/archref-go/` | Rename → `src/<project-name>-go/` (delete if Go not selected) |

# Acceptance Criteria

The epic is **done** when all of the following pass:

- [ ] All child features have `status: done`
- [ ] `src/<project-name>/` and/or `src/<project-name>-go/` exist with renamed classes and imports
- [ ] `.github/workflows/deploy.yml` — correct project name, env vars, and secrets mapped per [Variables](#variables)
- [ ] `cdk synth` (via `npm run cdk:run:stack` from `src/`) exits with code 0
- [ ] `npm test` from `src/` inside container passes ≥ 90 % branch coverage
- [ ] All placeholder values (`your-aws-account-id`, `<project-name>`, etc.) replaced — zero remaining
- [ ] `.env` files listed in `.gitignore` — no committed secrets
- [ ] No open blocking bugs

# Do NOT

- Copy `deploy.yml.template` — rename it to `deploy.yml` (step preserves `.gitignore`-compatible naming)
- Leave `<project-name>` or `your-aws-account-id` unresolved anywhere in the repo
- Commit `.env` files — verify `.gitignore` covers `env/*.env` before first commit

# Initialization Steps

## 1. Rename Sample Stacks
- Delete unused runtime: if Node.js **not** selected → `rm -rf src/archref`; if Go **not** selected → `rm -rf src/archref-go`
- Rename remaining: `mv src/archref src/<project-name>` and/or `mv src/archref-go src/<project-name>-go`
- Update all imports, class names, and file references (see [`archref-2_0.skill.md`](../../agents/skills/archref-2_0.skill.md) §1.2)
- Update `src/stacks.mjs` and `src/main.mjs` to reference new stack names
- Add renamed stack dir to `src/jest.config.mjs` projects array
- **CONSTRAINT**: Do NOT use `@planck-climate/planck-cdk` — raw CDK v2 constructs only

## 2. Initialize CI/CD (deploy.yml)
- Copy `.github/workflows/deploy.yml.template` → `.github/workflows/deploy.yml`
- Replace all `archref` → `<project-name>` (workflow name, stack references, var names)
- Map each variable from [Variables](#variables) to the corresponding `vars.*` / `secrets.*`
- Create GitHub Environments (`dev`, `test`, `prod`) with matching vars and secrets

## 3. Configure buildbox-cdk Container
- Ensure `../buildbox-cdk` exists with the `buildbox-cdk` service defined
- Update root `package.json` compose path to point at `../buildbox-cdk`
- Verify: `npm run buildbox-cdk:up` starts, `npm run buildbox-cdk:fish` opens shell

## 4. Environment Variables
- Set `ACCOUNT`, `REGION`, `HOSTED_ZONE_ID`, `DOMAIN_ZONE_NAME` per target account in `env/dev.env`, `env/test.env`, `env/prod.env`
- Edit `src/local.env` for MiniStack endpoints
- **CONSTRAINT**: verify `.gitignore` covers `env/*.env` before first commit

## 6. Verify
```bash
cd src
npm run node:build:dev
npm test
npm run cdk:run:stack    # dry-run synth
```
All three commands must exit with code 0.

# Dependencies

- `archref-2.0` template repo — source of the copied project
- `buildbox-cdk` — cloned at `../buildbox-cdk` alongside this project
- AWS account — CDK bootstrapped (`cdk bootstrap` completed)
- GitHub repo — Environments (`dev`, `test`, `prod`) created with matching vars/secrets

# Out of Scope

- Deploying to production — this epic covers initialization only
- Writing Lambda business logic — handled in subsequent epics
- Creating Docker Compose files — use the shared buildbox-cdk container
- Migrating from `@planck-climate/planck-cdk` — only raw CDK v2 is used

# Notes

- Follow [`archref-2_0.skill.md`](../../agents/skills/archref-2_0.skill.md) for naming conventions, QA gates, and project standards.
- `deploy.yml.template` contains `@github-var` / `@github-secret` annotations — must match GitHub Environment variables/secrets exactly.
- Container-based development uses `buildbox-cdk` (shared, not per-project Docker Compose).
- See [`docker-dockerfile.skill.md`](../../agents/skills/docker-dockerfile.skill.md) for buildbox-cdk container details.
