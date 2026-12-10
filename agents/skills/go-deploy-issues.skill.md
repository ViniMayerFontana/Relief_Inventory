# Go Deploy Issues Skill

Reusable skill for diagnosing and fixing Go build failures in containerised or restricted environments — zombie processes, cold caches, and offline module resolution.

> Cross-references: `ministack-deploy.skill.md` (container setup) · `lambda-go.skill.md` (Go Lambda patterns) · `dev-bestpractices.skill.md` (universal coding standards)

---

## 1. When to Use This Skill

- Go builds inside Docker containers leave zombie processes.
- First build after cache wipe is unusually slow (60–120s).
- Build fails with VCS-related errors (git not available, blocked, or in detached HEAD).
- Build fails with checksum database timeouts or network errors (offline/air-gapped environment).
- Build appears to hang or gets killed unexpectedly.

---

## 2. Root Cause Analysis

### 2.1 Zombie Processes

When a Go build toolchain is running inside a Docker container and the build parent process is killed (by `timeout`, OOM killer, or manual interruption), child compile/asm/link processes are orphaned. These orphans remain as **zombies**, consuming PID slots and potentially corrupting the build cache.

Common scenarios that trigger zombies:

| Scenario | Cause |
|----------|-------|
| Build wrapped in `timeout N` | `timeout` kills the parent, leaves `go` child processes |
| CI runner cancels a step | Sends SIGTERM to the shell, leaving compile children alive |
| Manual Ctrl+C | Kills the foreground process tree but background compile workers survive |

### 2.2 Cold Cache

On first build after a cache wipe (fresh container, new CI run, or `go clean -cache`), Go must recompile the entire standard library plus all dependency packages. This adds **60–120 seconds** to the first build.

### 2.3 Offline / Restricted Network

In air-gapped containers or CI runners with blocked external access:
- `GOPROXY` defaults to `https://proxy.golang.org` — fails if no network.
- Checksum database (`sum.golang.org`) is unreachable.
- `git` commands inside `go build` fail if VCS is blocked or not installed.
- `GONOSUMCHECK`, `GONOSUMDB`, and `GOPROXY=off` must be explicitly set.

---

## 3. Solutions

### 3.1 Prevent Zombie Processes

**Preferred: Remove `timeout` wrappers**

Never wrap Go build commands with `timeout`. Cold builds naturally take 60–120s. Allow them to run to completion.

```makefile
# ❌ Bad — timeout creates zombies
build:
	timeout 30 go build ./...

# ✅ Good — no timeout
build:
	go build ./...
```

**Reactive: Use the existing zombie reaper script**

The project already provides a zombie reaper at `scripts/reap-zombies.mjs` (part of the archref template). It iterates over `/proc`, finds orphaned Go compile/asm/link processes adopted by PID 1, and kills them.

Run it directly:

```bash
node scripts/reap-zombies.mjs
```

**Makefile integration:**

```makefile
# Run before every build
build: reap-zombies
	go build ./...

reap-zombies:
	node scripts/reap-zombies.mjs
```

### 3.2 Pre-Warm the Build Cache

Warm the cache before the first real build to avoid paying the cold-start penalty during CI or deploy:

```makefile
prewarm:
	go install std
	go build ./...
```

Run once after environment setup or after `go.mod` changes:

```bash
make prewarm
```

### 3.3 Persist GOCACHE Across Runs

Set a persistent cache directory and preserve it across container/CI runs:

```makefile
export GOCACHE := $(HOME)/.cache/go-build
```

- **Docker**: mount a named volume at `$(HOME)/.cache/go-build`.
- **CI (GitHub Actions)**: use `actions/cache@v4` with key based on `go.sum`.
- **General**: ensure the cache directory survives container restarts.

### 3.4 Offline Module Resolution

For air-gapped or network-restricted environments, force offline mode:

```makefile
export GONOSUMCHECK := *
export GONOSUMDB    := *
export GOPROXY      := off
export GOFLAGS      := -mod=mod -buildvcs=false
```

| Variable | Purpose |
|----------|---------|
| `GOPROXY=off` | Use only locally cached modules — no network calls |
| `-buildvcs=false` | Skip VCS stamping (required when git is blocked) |
| `GONOSUMCHECK` | Skip checksum database queries |
| `GONOSUMDB` | Skip checksum database lookups |

---

## 4. Diagnosis Commands

Before applying fixes, diagnose the problem:

```bash
# Check for zombie processes
ps aux | grep -E 'defunct|<defunct>' | grep -v grep

# Count zombies
ZOMBIES=$(awk '$1~/^[0-9]+$/ && $3=="Z" {count++} END{print count}' < /proc/stat)
echo "Zombies: ${ZOMBIES:-0}"

# Check build cache status
go env GOCACHE
go clean -cache -n   # dry-run: show what would be deleted

# Check module resolution mode
go env GOPROXY GONOSUMCHECK GONOSUMDB GOFLAGS

# Verify VCS is available
git --version 2>/dev/null || echo "WARNING: git not available — set -buildvcs=false"
```

---

## 5. Makefile Template

Apply all fixes in a single reusable Makefile snippet:

```makefile
# ── Go build fixes for containerised environments ──

export GONOSUMCHECK := *
export GONOSUMDB    := *
export GOPROXY      := off
export GOFLAGS      := -mod=mod -buildvcs=false
export GOCACHE      := $(HOME)/.cache/go-build

.PHONY: build prewarm reap-zombies

# Full build with zombie reaping
build: reap-zombies
	go build ./...

# Pre-warm build cache
prewarm:
	go install std
	go build ./...

# Reap orphaned Go compile processes
reap-zombies:
	node scripts/reap-zombies.mjs
```
