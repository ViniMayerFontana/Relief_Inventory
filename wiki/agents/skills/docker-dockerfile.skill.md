# Docker and Dockerfile Skill

Reusable skill for any agent that must create, update, review, or debug Dockerfiles, Docker Compose files, or container-based local workflows for PaperClipAI.

---

## 1. When to Use This Skill

Use this skill when the task involves:
- Creating or updating a `Dockerfile`.
- Designing a `docker-compose.yml` or related compose override file.
- Choosing a base image, runtime image, or build image.
- Packaging applications into reproducible container images.
- Hardening a container runtime for local or production use.
- Installing or running `paperclipai` in a containerized workflow.

Use it together with `linux.skill.md` for package management, shell behavior, and distro-specific commands.

---

## 2. Dockerfile Rules

### 2.1 Base Image Selection
- Choose the smallest base image that still supports the runtime and required tools.
- Match the image family to the application needs: Alpine, Debian/Ubuntu, or Amazon Linux 2023.
- Document the reason for the chosen base image in a comment near the `FROM` line.

### 2.2 Multi-Stage Builds
- Use multi-stage builds when the final runtime image should be smaller or safer than the build image.
- Keep compilers, package managers, and debug tools out of the final image whenever possible.
- Copy only the minimum artifacts needed for runtime.

### 2.3 Non-Root Runtime
- Run the final container as a non-root user.
- Create the user explicitly if the base image does not provide one.
- Avoid `sudo`; use build stages instead of privileged runtime steps.

### 2.4 `.dockerignore`
- Add a `.dockerignore` whenever the build context contains tests, node_modules, VCS metadata, env files, or build artifacts.
- Keep the build context as small as possible.

### 2.5 Health and Entrypoints
- Define an explicit `ENTRYPOINT` or `CMD`.
- Add a health check when the container exposes a long-lived service.
- Make startup commands deterministic and easy to override.

---

## 3. Docker Compose Rules

### 3.1 Service Design
- Name services clearly and keep ports, volumes, and env vars explicit.
- Prefer compose files that can run with minimal local setup.
- Document any dependency order that the startup sequence relies on.

### 3.2 Environment Variables
- Read configuration from environment variables instead of hard-coding values.
- Separate local-only values from secrets.
- Keep secrets out of compose files and committed env files.

### 3.3 Validation
- Run `docker compose config` before starting services.
- Validate the actual runtime behavior with a real container start, not just a syntax check.

---

## 4. Linux Container Rules

- Use `linux.skill.md` for distro-specific package manager commands and shell conventions.
- Prefer `#!/bin/sh` for portable scripts unless Bash features are required.
- Use the correct package manager: `apk`, `apt-get`, or `dnf`.
- Keep runtime images minimal and avoid unnecessary utilities.
- Do not rely on host-machine paths or host-only binaries when a container-local alternative exists.

---

## 5. PaperClipAI Workflow

- Install PaperClipAI only when the task explicitly requires it.
- Preferred command: `npm install -g paperclipai`.
- Standard onboarding command: `paperclipai onboard --yes --bind lan`.
- Document where the CLI is installed and how it is invoked in the final handoff.

---

## 6. Security Checklist

- Keep secrets out of image layers, compose files, and committed env files.
- Avoid `--privileged` unless a toolchain truly requires it and the reason is documented.
- Do not bake credentials into images.
- Prefer smallest-privilege volume mounts and network exposure.

---

## 8. ArchRef 2.0 Docker Compose Reference

When a user explicitly requests Docker Compose for an ArchRef 2.0 project, use this reference.

### 8.1 Container Naming Convention

All services in `docker-compose.yaml` must follow the pattern `<project-name>-<service-name>`.

- **Why?** Avoids name collisions between projects on the same host and simplifies log filtering.
- **Action**: Prefix each service name with the project name (lowercase, kebab-case). Update `container_name` and `hostname` accordingly.

### 8.2 Package JSON Synchronization

Whenever a service name is changed in `docker-compose.yaml`, the corresponding scripts in `package.json` must be updated.

- **Action**: Find scripts that interact with Docker (e.g., `docker exec`, `docker logs`, `docker compose run`) and update the service name argument.

### 8.3 Standard Docker Services

| Service | Container name | Purpose |
|---|---|---|
| `{project}` | `{project-name}` | Cloud-targeting CDK builds and deployments |
| `{project}-local` | `{project-name}-local` | Local development against MiniStack |
| `ministack` | `{project-name}-ministack` | Emulates AWS services on your machine |

### 8.4 Docker Configuration

Use `--env-file docker.env` so container names, port mappings, and directory paths are centralised:

**`docker.env`:**
```bash
BACKUP_DIR=backup
BUILD_DIR=build
CONTAINER_NAME={project-name}
MINISTACK_PORT=4566
SOURCE_DIR=src
WORK_DIR=/usr/dev/bin/project
```

**Shared volume mounts** (applied to both cloud and local services):
- `.gitignore` → `$WORK_DIR/.gitignore`
- `./backup` → `$WORK_DIR/backup`
- `./build` → `$WORK_DIR/build`
- `./src/node_modules` → `$WORK_DIR/build/node_modules`
- `./src` → `$WORK_DIR/src`
- `dev.env`, `test.env`, `prod.env` → `$WORK_DIR/`

### 8.5 Docker Commands

```bash
# Open a shell in the buildbox-cdk container
npm run buildbox-cdk:fish

# Bootstrap CDK and deploy all stacks to MiniStack in one command
cd src && cdklocal bootstrap && cdklocal deploy --all --require-approval never

# Stop all services
docker compose --env-file docker.env down
```

### 8.6 Docker Compose Security

- Don't expose unnecessary ports or volumes in docker-compose.yml.
- Keep secrets out of compose files and committed env files.
- Run containers as non-root where possible.

---

## 9. Quick Validation

Before handing off container work, verify:
- `docker build` succeeds.
- `docker compose config` succeeds when compose is used.
- Runtime starts as the intended non-root user.
- Any required local CLI setup, including `paperclipai`, is documented and reproducible.