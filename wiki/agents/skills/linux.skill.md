# Linux Environment Skill

Reusable skill for any agent that must run commands inside Linux-based containers or EC2/Lambda environments.  
Covers Alpine, Ubuntu/Debian, and Amazon Linux 2023 — the three distros used in this project's containers and Lambda runtimes.

---

## 1. Supported Distributions

| Distro | Base Image Example | Package Manager | libc |
|---|---|---|---|
| Alpine | `alpine:3.20` | `apk` | musl |
| Ubuntu / Debian | `ubuntu:24.04`, `debian:bookworm` | `apt` / `apt-get` | glibc |
| Amazon Linux 2023 | `public.ecr.aws/amazonlinux/amazonlinux:2023` | `dnf` | glibc |

---

## 2. Package Management

### 2.1 Alpine (`apk`)
```sh
# Install packages — always use --no-cache to avoid stale index files
apk add --no-cache curl bash jq

# Update index only (no install)
apk update

# Remove a package
apk del curl

# List installed packages
apk info
```

### 2.2 Ubuntu / Debian (`apt`)
```sh
# Always update before installing to avoid 404 errors on stale caches
apt-get update && apt-get install -y --no-install-recommends curl jq

# Clean up apt cache to reduce image size (add to same RUN layer in Dockerfiles)
apt-get clean && rm -rf /var/lib/apt/lists/*

# Check if a package is installed
dpkg -l curl
```

### 2.3 Amazon Linux 2023 (`dnf`)
```sh
# Install packages
dnf install -y curl jq

# Clean cache
dnf clean all

# List installed packages
dnf list installed
```

---

## 3. Shell Conventions

### 3.1 Shebang Selection
- Use `#!/bin/sh` for POSIX-portable scripts (works on Alpine's `/bin/sh` = `busybox`).
- Use `#!/bin/bash` only when you explicitly need bash features (arrays, `[[`, process substitution).
- Alpine does not ship `bash` by default — install it with `apk add --no-cache bash` or avoid it.

### 3.2 Safety Header
Every script must start with:
```sh
#!/bin/sh
set -euo pipefail
```
- `-e` — exit immediately on any non-zero exit code.
- `-u` — treat unset variables as errors.
- `-o pipefail` — a pipeline fails if any command in it fails (not just the last).

### 3.3 POSIX-Safe Constructs
| Avoid (bash-only) | Use instead (POSIX sh) |
|---|---|
| `[[ -z "$VAR" ]]` | `[ -z "$VAR" ]` |
| `$(( a + b ))` | `$(( a + b ))` ✓ (POSIX arithmetic) |
| `local var=value` | `var=value` (POSIX has `local` in functions — it's fine) |
| `source file` | `. file` |
| `echo -e "text\n"` | `printf 'text\n'` |

---

## 4. File System

| Path | Purpose |
|---|---|
| `/tmp` | Temporary files — writable, cleared on reboot; 512 MB limit in Lambda |
| `/var/task` | Lambda deployment package root (read-only at runtime) |
| `/opt` | Lambda layer content (read-only at runtime) |
| `/etc/os-release` | Detect distro: `cat /etc/os-release` |
| `/proc/self/status` | Process memory and limits |

### 4.1 Check Available Disk Space
```sh
df -h /tmp
```

### 4.2 Detect Distro at Runtime
```sh
if [ -f /etc/alpine-release ]; then
  echo "Alpine"
elif grep -qi "amazon linux" /etc/os-release 2>/dev/null; then
  echo "Amazon Linux"
else
  echo "Debian/Ubuntu"
fi
```

---

## 5. Networking

### 5.1 curl
```sh
# Follow redirects, fail on HTTP error, silent mode, output to file
curl -fsSL -o /tmp/output.json "https://example.com/api"

# POST JSON
curl -fsSL -X POST \
  -H "Content-Type: application/json" \
  -d '{"key":"value"}' \
  "https://example.com/api"
```

### 5.2 MiniStack Endpoints
| Context | Endpoint |
|---|---|
| Inside Docker container | `http://localhost.ministack.cloud:4566` |
| From host machine | `http://localhost:4566` |

```sh
# Health check MiniStack from inside container
curl -s http://localhost.ministack.cloud:4566/health | jq .
```

### 5.3 DNS Resolution Inside Containers
- Alpine containers use musl's DNS resolver — it does not support search domains by default.
- If DNS fails inside Alpine, check `/etc/resolv.conf` and ensure a valid nameserver is set.
- Use `nslookup` (from `busybox`) or install `bind-tools` for `dig`.

---

## 6. Process Management

### 6.1 Background Jobs in Containers
```sh
# Start process in background
my-server &
SERVER_PID=$!

# Wait for it to be ready (poll port 8080 up to 30 seconds)
i=0
while ! nc -z localhost 8080 2>/dev/null; do
  i=$(( i + 1 ))
  if [ "$i" -ge 30 ]; then
    echo "Server did not start in time" >&2
    exit 1
  fi
  sleep 1
done

# Stop it cleanly
kill "$SERVER_PID"
```

### 6.2 Signal Handling
Lambda sends `SIGTERM` 300 ms before forcefully killing the process.  
Register a trap to flush logs or close connections:
```sh
cleanup() {
  echo "Received SIGTERM — shutting down" >&2
}
trap cleanup TERM INT
```

---

## 7. Debugging

### 7.1 Enable Trace Mode
```sh
set -x        # print every command before execution
# ... commands ...
set +x        # turn off trace
```

### 7.2 Inspect Running Processes
```sh
ps aux                  # all processes (Alpine: busybox ps; install procps for full output)
ss -tlnp                # listening TCP ports (replace netstat on modern distros)
```

### 7.3 Check Exit Codes
```sh
some-command
echo "Exit code: $?"
```

### 7.4 Read Kernel/Process Limits
```sh
cat /proc/self/status   # memory, threads
ulimit -a               # shell resource limits
```

---

## 8. Security

### 8.1 Run as Non-Root
Never run application processes as `root` inside containers.

```sh
# Alpine
adduser -D -u 1001 appuser
su-exec appuser my-command     # requires: apk add --no-cache su-exec

# Ubuntu / Amazon Linux
useradd -r -u 1001 -m appuser
su -s /bin/sh appuser -c "my-command"
```

### 8.2 Drop Capabilities (Dockerfile)
```dockerfile
USER 1001:1001
```
Always set a non-root `USER` in Dockerfiles. Do not use `--privileged` unless absolutely required by the toolchain.

### 8.3 Avoid `sudo` in Containers
`sudo` is not installed by default in minimal images and should never be added.  
Use a multi-stage Dockerfile to perform root operations in a build stage and run the final image as non-root.

### 8.4 Secrets
- Never write secrets to disk inside a container.
- Pass secrets via environment variables from AWS Secrets Manager or SSM Parameter Store.
- Scrub secrets from shell history: prefix the command with a space (works in bash, not all shells).
