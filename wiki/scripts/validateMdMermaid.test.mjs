// validateMdMermaid.test.mjs — unit + CLI integration tests for validateMdMermaid.mjs.
// Runner: node --test scripts/validateMdMermaid.test.mjs (Node built-in runner, zero dependencies).
// Prerequisite: npm i -g @probelabs/maid — tests that load the library need it available.
import { test, after } from 'node:test';
import assert from 'node:assert/strict';
import { mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { execFileSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';

import { findUnclosedFence, validateMarkdown, loadMaid } from './validateMdMermaid.mjs';

// Absolute path of the CLI script, used by the spawned-process integration tests.
const SCRIPT_PATH = fileURLToPath(new URL('./validateMdMermaid.mjs', import.meta.url));

// ---------------------------------------------------------------------------
// Fixtures — line numbers in the comments are 1-based ABSOLUTE markdown lines.
// They are the source of truth for the absolute-line assertions below.
// ---------------------------------------------------------------------------
const VALID_MD = ['# Report', '', '```mermaid', 'flowchart TD', '  A[Start] --> B[End]', '```', ''].join('\n');

// Broken node bracket on absolute line 7 (content line 2; block's first content line is 6).
const BROKEN_MD = [
    '# Report',
    '',
    'Some intro paragraph.',
    '',
    '```mermaid',        // 5
    'flowchart TD',      // 6 — first content line of the block
    '  A[Start] --> B{Decision', // 7 — error line
    '```',
    '',
].join('\n');

// Two diagrams: the first is valid, the second (0-based index 1) is broken on line 10.
const TWO_DIAGRAMS_MD = [
    '# Report',
    '',
    '```mermaid',   // 3
    'flowchart TD', // 4
    '  A --> B',    // 5
    '```',          // 6
    '',
    '```mermaid',   // 8
    'flowchart TD', // 9 — first content line of the second block
    '  X{Broken',   // 10 — error line
    '```',
    '',
].join('\n');

// Maid's sequence "create" heuristic emits WARNINGS (not errors) for messages like
// "Create stacks" — the gate must stay green (exit 0) for warnings-only files.
const WARNINGS_ONLY_MD = [
    '# Report',
    '',
    '```mermaid',
    'sequenceDiagram',
    '    Main->>Stack: Create stacks',
    '    Stack->>Constructor: load constructor',
    '```',
    '',
].join('\n');

// Unclosed fence: the fence error sits on line 3 and the truncated block is still
// validated by maid, producing a second error on absolute line 5.
const UNCLOSED_MD = ['# Report', '', '```mermaid', 'flowchart TD', '  A[Start] --> B{Decision'].join('\n');

// Shared temp directory for CLI fixtures, removed after the whole file has run.
const tempDir = mkdtempSync(join(tmpdir(), 'mdmermaid-'));
const writeTemp = (name, content) => {
    const filePath = join(tempDir, name);
    writeFileSync(filePath, content, 'utf8');
    return filePath;
};
after(() => rmSync(tempDir, { recursive: true, force: true }));

// ---------------------------------------------------------------------------
// findUnclosedFence — fence-state scanner
// ---------------------------------------------------------------------------
test('findUnclosedFence returns null when all fences are closed', () => {
    assert.equal(findUnclosedFence(VALID_MD.split('\n')), null);
});

test('findUnclosedFence reports an unclosed fence with its 1-based opening line', () => {
    const lines = ['```mermaid', 'flowchart TD', '  A --> B'];
    assert.deepEqual(findUnclosedFence(lines), { line: 1, fence: '```', info: 'mermaid' });
});

test('findUnclosedFence ignores a different fence token while inside a fence', () => {
    // ``` inside a ~~~ fence is plain content, not a fence boundary.
    const lines = ['~~~', '```mermaid', '  A --> B', '~~~'];
    assert.equal(findUnclosedFence(lines), null);
});

test('findUnclosedFence ignores indented code blocks (4 leading spaces)', () => {
    const lines = ['    ```mermaid', '  A --> B'];
    assert.equal(findUnclosedFence(lines), null);
});

test('findUnclosedFence detects unclosed tilde fences', () => {
    const lines = ['~~~sh', 'echo hi'];
    assert.deepEqual(findUnclosedFence(lines), { line: 1, fence: '~~~', info: 'sh' });
});

// ---------------------------------------------------------------------------
// validateMarkdown — pure validation logic (maid injected as a parameter)
// ---------------------------------------------------------------------------
test('validateMarkdown returns a valid report for one valid diagram', async () => {
    const maid = await loadMaid();
    const report = validateMarkdown(VALID_MD, maid);
    assert.equal(report.valid, true);
    assert.equal(report.errorCount, 0);
    assert.equal(report.warningCount, 0);
    assert.equal(report.diagramCount, 1);
    assert.equal(report.diagramsWithDiagnostics, 0);
    assert.equal(report.file, null);
});

test('validateMarkdown handles markdown without mermaid blocks', async () => {
    const maid = await loadMaid();
    const report = validateMarkdown('# Just text\n\nNo diagrams here.\n', maid);
    assert.equal(report.valid, true);
    assert.equal(report.diagramCount, 0);
});

test('validateMarkdown maps diagram errors to absolute markdown lines', async () => {
    const maid = await loadMaid();
    const report = validateMarkdown(BROKEN_MD, maid);
    assert.equal(report.valid, false);
    assert.equal(report.errorCount, 1);
    const [error] = report.errors;
    assert.equal(error.line, 7); // absolute line of "  A[Start] --> B{Decision"
    assert.equal(error.column > 0, true);
    assert.equal(error.diagram, 0);
    assert.equal(error.diagramType, 'flowchart');
    assert.equal(error.severity, 'error');
    assert.ok(error.code, 'maid diagnostics must carry a code');
    assert.ok(error.message);
});

test('validateMarkdown attributes errors to the correct diagram of several', async () => {
    const maid = await loadMaid();
    const report = validateMarkdown(TWO_DIAGRAMS_MD, maid);
    assert.equal(report.diagramCount, 2);
    assert.equal(report.diagramsWithDiagnostics, 1);
    assert.equal(report.errorCount, 1);
    assert.equal(report.errors[0].diagram, 1);
    assert.equal(report.errors[0].line, 10); // absolute line of "  X{Broken"
});

test('validateMarkdown keeps the gate green for warnings-only files', async () => {
    const maid = await loadMaid();
    const report = validateMarkdown(WARNINGS_ONLY_MD, maid);
    assert.equal(report.valid, true);
    assert.equal(report.errorCount, 0);
    assert.ok(report.warningCount >= 1, 'expected the create-heuristic warning to be surfaced');
    assert.equal(report.errors[0].severity, 'warning');
});

test('validateMarkdown reports an unclosed fence and still validates the truncated block', async () => {
    const maid = await loadMaid();
    const report = validateMarkdown(UNCLOSED_MD, maid);
    assert.equal(report.valid, false);
    assert.equal(report.errorCount, 2);
    const fenceError = report.errors.find((e) => e.code === 'MD-FENCE-UNCLOSED');
    assert.ok(fenceError, 'expected an MD-FENCE-UNCLOSED diagnostic');
    assert.equal(fenceError.line, 3);
    const diagramError = report.errors.find((e) => e.code !== 'MD-FENCE-UNCLOSED');
    assert.equal(diagramError.line, 5); // truncated block content is still checked
});

test('validateMarkdown forwards the file name into the report', async () => {
    const maid = await loadMaid();
    const report = validateMarkdown(VALID_MD, maid, { file: 'doc.md' });
    assert.equal(report.file, 'doc.md');
});

// ---------------------------------------------------------------------------
// loadMaid — library resolution
// ---------------------------------------------------------------------------
test('loadMaid returns a cached maid module exposing validate()', async () => {
    const first = await loadMaid();
    const second = await loadMaid();
    assert.equal(first, second);
    assert.equal(typeof first.validate, 'function', 'is @probelabs/maid installed? (npm i -g @probelabs/maid)');
});

// ---------------------------------------------------------------------------
// CLI — spawned-process integration tests (exit codes and output streams)
// ---------------------------------------------------------------------------
test('CLI exits 0 and prints a JSON success report to stdout for a valid file', () => {
    const file = writeTemp('valid.md', VALID_MD);
    const stdout = execFileSync(process.execPath, [SCRIPT_PATH, file], { encoding: 'utf8' });
    const report = JSON.parse(stdout);
    assert.equal(report.valid, true);
    assert.equal(report.errorCount, 0);
    assert.equal(report.file, file);
});

test('CLI exits 0 with warningCount on stdout for a warnings-only file', () => {
    const file = writeTemp('warnings.md', WARNINGS_ONLY_MD);
    const stdout = execFileSync(process.execPath, [SCRIPT_PATH, file], { encoding: 'utf8' });
    const report = JSON.parse(stdout);
    assert.equal(report.valid, true);
    assert.equal(report.errorCount, 0);
    assert.ok(report.warningCount >= 1);
});

test('CLI exits 1 and prints the JSON report to stderr for an invalid file', () => {
    const file = writeTemp('broken.md', BROKEN_MD);
    assert.throws(
        () => execFileSync(process.execPath, [SCRIPT_PATH, file], { encoding: 'utf8' }),
        (err) => {
            assert.equal(err.status, 1);
            const report = JSON.parse(err.stderr);
            assert.equal(report.valid, false);
            assert.ok(report.errorCount >= 1);
            assert.equal(report.errors[0].line, 7);
            return true;
        },
    );
});

test('CLI exits 2 and prints usage when no argument is given', () => {
    assert.throws(
        () => execFileSync(process.execPath, [SCRIPT_PATH], { encoding: 'utf8' }),
        (err) => {
            assert.equal(err.status, 2);
            assert.match(err.stderr, /Usage/);
            return true;
        },
    );
});

test('CLI exits 2 and prints a JSON error for a non-existent file', () => {
    assert.throws(
        () => execFileSync(process.execPath, [SCRIPT_PATH, 'definitely-missing-file.md'], { encoding: 'utf8' }),
        (err) => {
            assert.equal(err.status, 2);
            const parsed = JSON.parse(err.stderr);
            assert.match(parsed.error, /not found/i);
            return true;
        },
    );
});
