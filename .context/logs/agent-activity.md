| Date | Agent | Action | Files |
|---|---|---|---|
| 2026-12-29 | lead | Startup: read session_context + team.json; validated team source | `.context/team.json` |
| 2026-12-29 | lead | Registered dev-php, dev-vuejs, tester, code-reviewer; fixed `instructions` paths to `.agents/agents/*.md`; validation passed (6 agents) | `.context/team.json` |
| 2026-12-29 | lead | Authored epic "Dev environment baseline" + 4 feature issues (Docker stack, package.json trim, full Pest run, Husky); bodies + idempotent create.sh staged | `/tmp/ri-issues/*` (temp) |
| 2026-12-29 | lead | Issue/label creation blocked: gh PAT 403 (needs Issues:write). Escalated to user in session_context | `.context/session_context.md` |
| 2026-12-29 | lead | Fixed `npm run test:integration` autoload failure: diagnosed bare php85 (no ext, no composer, no root); built user-space toolchain in `~/php-ext` (27 php85-* + dom/simplexml/xmlwriter/xmlreader/phar pkgs via `apk fetch --cache-dir`, Alpine conf.d as PHP_INI_SCAN_DIR) + Composer 2.11.4 → `~/.local/bin`; `composer install` exit 0 (151 pkgs) | `~/php-ext/*`, `vendor/` |
| 2026-12-29 | lead | Ran Feature suite: Pest runs; all tests fail `SQLSTATE[HY000] [2002] Connection refused 127.0.0.1:3306` — no MariaDB in this container; escalated (host: compose plugin / DB exposure) | — |
| 2026-12-29 | lead | `npm run test:rstation`: initialized uninitialized submodule `rstation/platform` (fiforms/slideannouncer @8132c54); suite → 564 passed / 17 skipped / 2 failed in 28s. Both failures are buildbox (musl/busybox) artifacts: yescrypt unsupported by musl libcrypt; `df --output=avail` unsupported by busybox. Not regressions | `rstation/platform` (submodule) |
| 2026-12-29 | lead | gitleaks full-history scan (680 commits): 27 findings, all false positives (test fixture passwords + doc placeholder JWTs); added `sec:gitleaks` script + `.gitleaks.toml` allowlist; `npm run sec:gitleaks` exits 0 | `package.json`, `.gitleaks.toml` |
