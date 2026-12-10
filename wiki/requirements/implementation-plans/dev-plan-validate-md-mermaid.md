# Dev Plan — validateMdMermaid (Markdown Mermaid Validator Script)

## 1. Objective

Create a zero-dependency Node.js CLI script that validates a Markdown file and reports errors —
with special focus on **Mermaid diagrams** declared inside ` ```mermaid ` fenced code blocks.
The script extracts every Mermaid block with `@probelabs/maid` (installed globally),
validates each diagram with the same library, maps diagram-relative error lines back to
**absolute Markdown line numbers**, and additionally detects unclosed code fences.
Output is a machine-readable JSON report (for AI agents to consume) written to `stderr`
on failure / `stdout` on success, with exit codes `0` (valid), `1` (validation failure),
`2` (usage or I/O error).

Verified library facts (probed against `@probelabs/maid@0.0.29`):
- `extractMermaidBlocks(text)` → `[{ content, startLine, endLine, info, fence }]` where
  `startLine` is the **first content line** (1-based), not the fence line.
- `validate(text)` → `{ type: DiagramType, errors: ValidationError[] }` (synchronous).
- `offsetErrors(errors, lineOffset)` adds `lineOffset` to each error's `line`.
  Correct mapping to absolute Markdown lines is therefore `offsetErrors(errors, block.startLine - 1)`.
- `ValidationError` shape: `{ line, column, message, severity, code?, hint?, length? }`.

## 2. Files to Create or Edit

```
scripts/
├── validateMdMermaid.mjs          — CLI entry + exported pure validation logic
├── validateMdMermaid.test.mjs     — Node built-in test runner (node:test) unit + CLI integration tests
└── README.md                      — documents the validator (usage, output contract, exit codes)
requirements/implementation-plans/
└── dev-plan-validate-md-mermaid.md — this plan
```

No existing files are modified.

## 3. Environment Variables Required

| Variable | Type | Rule | Required |
|---|---|---|---|
| `MAID_ROOT` | string (directory path) | If set, must point to a directory that contains `@probelabs/maid` (e.g. a global `node_modules`). Validated with `existsSync` at use time; otherwise ignored. | No |

Resolution order for the library: (1) bare `import('@probelabs/maid')` — works when the
package is installed locally in the consuming project; (2) `MAID_ROOT`; (3) `npm root -g`
(spawned once, result cached). No other environment variables are read. There are no env
vars that require Joi schema validation at startup.

**Documented deviations from the Node.js profile** (workspace context, not a Lambda):
- No Joi dependency: this workspace has no `package.json`/`node_modules`; the script must
  run standalone against the globally installed `@probelabs/maid`. Input is a file path,
  validated with `fs.existsSync` guard clauses instead of a schema.
- Test runner is `node --test` (built-in, zero deps) instead of Jest — no Jest config or
  `package.json` exists in this repository; adding one is out of scope for this task.
- File naming follows the repo's `scripts/` neighbors (see below): camelCase is still used
  for the `.mjs` files per profile.

## 4. Test Cases (TDD)

All tests in `scripts/validateMdMermaid.test.mjs`, using `node:test` + `node:assert`.
Fixtures are Markdown strings written to temp files by the tests themselves.

Pure logic — `findUnclosedFence`:
- ✅ Returns `null` when all fences are closed.
- ❌ Returns the opening line number and fence token for an unclosed ` ``` ` fence.
- ❌ Ignores fences inside a different fence type (```` ``` ```` inside `~~~` is content).

Pure logic — `validateMarkdown`:
- ✅ Success path: Markdown with one valid `flowchart` → `valid: true`, `errorCount: 0`, `diagramCount: 1`.
- ✅ Markdown with no Mermaid blocks → `valid: true`, `diagramCount: 0`.
- ❌ Markdown with an unclosed node bracket (`A{Decision`) → `valid: false`, one error,
  `line` equals the **absolute** Markdown line of that node (verified manually: content
  line 2 of a block whose first content line is 7 → absolute line 8).
- ❌ Error carries `diagramType` (e.g. `flowchart`) and maid fields `code`, `hint`, `severity`, `column`.
- ❌ Two diagrams where only the second is broken → error has `diagram: 1` (0-based index)
  and `diagramsWithErrors === 1`.
- ❌ Unclosed Mermaid fence → one `MD-FENCE-UNCLOSED` error with the fence's opening line,
  and the truncated block content is still validated by maid.

CLI integration (spawned via `child_process.execFileSync(process.execPath, [...])`):
- ✅ Valid file → exit `0`, JSON on **stdout** with `valid: true`.
- ❌ Invalid file → exit `1`, JSON on **stderr** with `valid: false` and `errorCount ≥ 1`.
- ❌ Missing argument → exit `2`, usage text on stderr.
- ❌ Non-existent file → exit `2`, error JSON on stderr.

## 5. Implementation Steps

1. Write `scripts/validateMdMermaid.test.mjs` (all cases from §4) — tests fail (module missing).
2. Implement `scripts/validateMdMermaid.mjs`:
   - Header comment stating purpose and output contract; `/* eslint-disable no-console */` (CLI prints).
   - `findUnclosedFence(lines)` — fence-state scanner (```` ``` ````/`~~~`, 0–3 leading spaces, info strings).
   - `loadMaid()` — async resolver with bare-import → `MAID_ROOT` → `npm root -g` fallback, cached per process.
   - `validateMarkdown(text, maid)` — pure function: unclosed-fence check + per-block
     `validate()` + `offsetErrors(errors, block.startLine - 1)`; builds the report
     `{ valid, file, diagramCount, diagramsWithErrors, errorCount, errors[] }`.
   - `main()` CLI: guard clauses for usage (exit 2) and file existence (exit 2); JSON report
     to stderr + exit 1 on errors; JSON success message to stdout + exit 0.
   - ESM only (`import`/`export`), no `require()`, camelCase names, guard clauses/early returns.
3. Run the test suite; fix until green.
4. Live-run the CLI against real repository files containing Mermaid
   (`agents/skills/tests-e2e-ministack.skill.md`, `agents/skills/openapi-spec.skill.md`).
5. Write `scripts/README.md` (usage, JSON contract, exit codes, `MAID_ROOT`).
6. Clean up probe artifacts.

## 6. Validation Commands

```bash
# Unit + CLI integration tests (from project root)
node --test scripts/validateMdMermaid.test.mjs

# Live validation of real Markdown files
node scripts/validateMdMermaid.mjs agents/skills/tests-e2e-ministack.skill.md
node scripts/validateMdMermaid.mjs agents/skills/openapi-spec.skill.md

# Exit codes
node scripts/validateMdMermaid.mjs missing.md; echo "exit=$?"   # expected 2
node scripts/validateMdMermaid.mjs                               # expected 2 (usage)
```

Prerequisite: `npm i -g @probelabs/maid` (already installed on this machine, v0.0.29).
