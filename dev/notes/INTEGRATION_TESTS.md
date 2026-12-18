# Integration tests: environment, pitfalls, and the suite pyramid

What the Feature suite expects from the machine it runs on, what has broken it in the past
(each item below was a real incident), and how the suites are layered for different moments.
Read `dev/TESTING.md` first for the database-isolation rules this builds on.

## The suite pyramid (package.json)

| Command | Suite | What it covers | When |
|---|---|---|---|
| `npm run test:smoke` | 19 hand-picked files | Auth, password flows, session security, permission middleware/escalation, device+PIN+Turnstile, user admin; dashboard/order-entry/receiving as basic-function canaries | **husky pre-push** (~7 min on the Windows/Docker box; seconds natively) |
| `npm run test:quick` | phpunit.xml `Quick` | Everything except the monsters | The dev loop, pre-merge |
| `npm run test:heavy` | phpunit.xml `Heavy` | Instance backup/restore, warehouse provisioning, restore wizard, simulator, training reset (~76 tests, minutes each) | Occasionally |
| `npm run test:integration:parallel` | `Feature`, `--parallel` | All 1201 tests | Before a release |

Why the smoke file list lives in `package.json` and not a phpunit testsuite: Pest resolves
`<file>`-only testsuites in `--parallel` runs but reports "No tests found" for them serially,
and the smoke suite must run serially — the fixed cost of four parallel workers (each boots
Laravel and loads the schema snapshot through the DB client) dwarfs a 19-file suite. Small
suites go serial; big suites go parallel.

SetupWizardTest and WarehouseSimulatorTest are deliberately NOT in smoke: both seed the whole
item catalog (~thousands of inserts). On a native DB that is seconds; through the Windows
Docker bridge it is 20+ minutes.

## Environment requirements (non-native machines)

The suite needs a real MariaDB (never sqlite — see TESTING.md) plus the `mariadb`/`mariadb-dump`
binaries discoverable on PATH. On the Windows dev box both live in the `ri-test-mariadb` Docker
container, reached through `tools/bin/`:

- `tools/bin/mariadb.cmd` / `mariadb-dump.cmd` / `mysql.cmd` → `ri-mariadb-bridge.php`. One PHP
  process per call: forwards `MYSQL_PWD`, drops `--host/--port` (the container talks to itself),
  captures `--result-file=<windows path>` and redirects the child's stdout to it (the container
  cannot write host paths), streams stdin for SQL loads.
- A cross-process flock (`.bridge.lock`) serializes docker-exec calls: concurrent Pest workers
  otherwise stall Docker Desktop's exec subsystem for minutes.
- stdin is fully forwarded and closed BEFORE draining output. Interleaved pumping deadlocks:
  on Windows, `stream_select()` over proc_open pipes blocks past its timeout while the child's
  stdin pipe is still open. Never put php://stdin in a select with proc_open pipes either — same
  effect.
- WeasyPrint (PDF tests) comes from a conda-forge env (`micromamba envs/ri`, GTK DLLs included),
  wired via `LARAVEL_PDF_WEASYPRINT_BINARY` in the git-ignored `.env.testing`.

On a native Linux/macOS box none of the bridge machinery matters — the same suite runs in
minutes. The bridge exists so the Windows host can share the dev's MariaDB-in-Docker setup.

## Incident log: root causes and the fixes that stay

**1. Everything fails at `CREATE DATABASE test_reliefinventory_control` (access denied).**
The phpunit.xml only overrides DB_CONNECTION/DB_DATABASE; credentials come from `.env`, and a
MariaDB reached through Docker NAT sees the host as the bridge gateway, not localhost. Fix:
a dedicated test container on its own port + a git-ignored `.env.testing` (APP_KEY included —
Laravel loads it wholesale when APP_ENV=testing, so an .env.testing with only DB_* rows loses
the key) + the TESTING.md grants, with `user_host '%'` for every connection the app makes.

**2. The suite hangs forever at a PDO `prepare()` (metadata lock).** Three cooperating causes:
- RefreshDatabase resolves connections BY NAME at teardown; a mid-test `DB::purge()` (warehouse
  switching) swaps the object, the rollback lands on a fresh no-op connection, and the original
  PDO leaks with its transaction open. Fix: `tests/RefreshDatabaseFromSnapshot.php` captures the
  Connection OBJECTS at begin and rolls those back.
- RestoreTest's `migrate:fresh` ran while the test's own transaction was still open on another
  connection to the SAME database. Fix: `SchemaSnapshot::fresh()` rolls the test transactions
  back and re-points the warehouse context before wiping.
- `pruneOldTestWarehouses()` raced against sibling workers (and itself) deleting folders that
  were in use. Fix: recursive freshness check + touching the active warehouse's folder at
  registration + tolerating a sibling having already deleted the folder.

**3. The whole run dies mid-suite with "Maximum execution time exceeded" at random spots.**
On Windows PHP's execution timer counts wall-clock time and is never reset between tests — so a
300s ini kills the process (often inside Termwind output rendering, between tests) after five
minutes of ACCUMULATED runtime, no matter how fast each test is. Fix: `tests/Pest.php`
beforeEach calls `set_time_limit()` (per-test guard), and `tests/bootstrap.php` disables it for
the parallel PARENT (detect: no `PARATEST` env — paratest sets it only on workers), which runs
no tests and would otherwise die while orchestrating. Note the guard is blind to hangs inside
subprocess pipe waits — those need process-list forensics, not timers.

**4. Reverb broadcast events never dispatched in tests.** `PrintBroadcaster` sends via
`DB::afterCommit`, and a test transaction never commits. Fix:
`tests/InlineAfterCommitTransactionsManager.php` runs afterCommit callbacks inline in tests.

**5. Half the report/PDF tests 500 with parse errors.** The pt-BR translation commit shipped
broken Blades: a missing `)` in two report subtitles, JS object syntax `{ p0: ... }` where a PHP
array belonged, and class names with the backslashes stripped (`CarbonCarbon`,
`AppSupportTrainingGuide`). `php artisan view:cache` + `php -l` over `storage/framework/views/*.php`
finds these in seconds — do that after touching translation strings in Blade expressions.

**6. `escapeshellarg()` quoting assertions.** Tests asserting single-quoted args fail on Windows
(double quotes). Fix: build expectations with `escapeshellarg()` itself, and skip POSIX-only
markers (`setsid`) on Windows. `BackupService::filesIn()` also had a production bug here: zip
entry paths built from `getPathname()` carry `\` on Windows and the restore correctly refuses
them — entry paths are always forward-slashed now.

**7. Warehouse user grants.** Tests that hardcode `'ri_x'@'localhost'` break anywhere the
connection arrives as another host (Docker NAT, remote CI). Use
`config('warehouses.provisioning.user_host')` in test SQL, never a literal host.

**8. `rm -rf` in test cleanup.** Not a Windows command; it silently leaves garbage and errors in
logs. Use `File::deleteDirectory()`.

## Operating notes

- One suite at a time against the test database: two concurrent runs (e.g. a stray terminal)
  deadlock on metadata locks and look exactly like bug #2.
- After a reboot: Docker Desktop must be up (the container restarts itself via
  `--restart unless-stopped`); terminals must be re-opened to pick up the user PATH
  (tools/bin + the weasyprint env).
- The schema snapshot (`storage/framework/testing/schema-snapshot-*.sql`) makes suite restarts
  cheap. Deleting it is always safe (it rebuilds) but costs ~50s of migrations.
- `npm run test:smoke` on the Docker-bridge box is ~7 min; budget accordingly for pre-push
  (or `--no-verify` when iterating).
