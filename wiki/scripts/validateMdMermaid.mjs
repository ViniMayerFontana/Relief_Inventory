/* eslint-disable no-console */
// validateMdMermaid.mjs — validates the Mermaid diagrams inside a Markdown file.
// Extracts every ```mermaid fenced block with @probelabs/maid, validates each diagram,
// maps diagram-relative error lines back to ABSOLUTE markdown lines, and detects
// unclosed code fences (a broken fence would otherwise hide a diagram from validation).
//
// Output contract (designed so an AI agent can read the JSON and act on it):
//   - hard errors found → JSON report on stderr, exit 1
//   - warnings only    → JSON on stdout, exit 0 (warnings listed in the report)
//   - file is valid    → JSON report on stdout, exit 0
//   - usage/IO error   → message on stderr, exit 2
//
// Usage: node scripts/validateMdMermaid.mjs <file.md>

import { existsSync, readFileSync } from 'node:fs';
import { execSync } from 'node:child_process';
import { join } from 'node:path';
import { pathToFileURL } from 'node:url';

// Matches an opening/closing fence line: 0-3 leading spaces, 3+ backticks or tildes.
// Four or more leading spaces is an indented code block in CommonMark, not a fence.
const FENCE_LINE = /^ {0,3}(`{3,}|~{3,})/;

/**
 * Scan markdown lines and find a code fence that is opened but never closed.
 *
 * @param {string[]} lines - markdown source split into lines
 * @returns {{ line: number, fence: string, info: string } | null} opening fence details, or null
 */
export function findUnclosedFence(lines) {
    let open = null;
    for (let index = 0; index < lines.length; index += 1) {
        const line = lines[index];
        const match = line.match(FENCE_LINE);
        if (open) {
            // A closing fence must reuse the same fence character with no info string.
            const isClosing = match && match[1][0] === open.char && line.slice(match[0].length).trim() === '';
            if (isClosing) open = null;
            continue;
        }
        if (match) {
            open = {
                line: index + 1, // 1-based markdown line of the opening fence
                fence: match[1],
                char: match[1][0],
                info: line.slice(match[0].length).trim(),
            };
        }
    }
    return open ? { line: open.line, fence: open.fence, info: open.info } : null;
}

/**
 * Resolve the @probelabs/maid module. Resolution order:
 *   1. bare import — works when maid is installed in the consuming project's node_modules
 *   2. MAID_ROOT env var — directory containing @probelabs/maid (container override)
 *   3. `npm root -g` — global installation (the default on this machine)
 * The result is memoized for the process lifetime: this is a single-shot CLI, not a
 * Lambda handler, so a module-level cache cannot leak state between invocations.
 *
 * @returns {Promise<object>} the maid module namespace
 */
let maidCache = null;
export async function loadMaid() {
    if (maidCache) return maidCache;
    try {
        maidCache = await import('@probelabs/maid');
        return maidCache;
    } catch {
        // Fall through to the explicit-location strategies below.
    }
    const customRoot = process.env.MAID_ROOT;
    if (customRoot && existsSync(customRoot)) {
        const customUrl = pathToFileURL(join(customRoot, '@probelabs', 'maid', 'out', 'index.js')).href;
        maidCache = await import(customUrl);
        return maidCache;
    }
    const globalRoot = execSync('npm root -g', { encoding: 'utf8' }).trim();
    const globalUrl = pathToFileURL(join(globalRoot, '@probelabs', 'maid', 'out', 'index.js')).href;
    try {
        maidCache = await import(globalUrl);
    } catch (error) {
        throw new Error(`Unable to load @probelabs/maid (tried local install, MAID_ROOT, ${globalRoot}). Install it with: npm i -g @probelabs/maid. Cause: ${error.message}`);
    }
    return maidCache;
}

/**
 * Validate every mermaid block of a markdown document. Pure function: the maid module
 * is injected, so unit tests never depend on how the library is resolved.
 *
 * @param {string} markdownText - full markdown source
 * @param {object} maid - the @probelabs/maid module namespace
 * @param {{ file?: string }} [options] - optional file name carried into the report
 * @returns {{ valid: boolean, file: string|null, diagramCount: number, diagramsWithErrors: number, errorCount: number, errors: object[] }}
 */
export function validateMarkdown(markdownText, maid, options = {}) {
    const lines = markdownText.split(/\r?\n/);
    const diagnostics = [];
    const blocks = maid.extractMermaidBlocks(markdownText);
    const diagramsWithDiagnostics = new Set();

    // Markdown-level check first: an unclosed fence is always a defect, even when the
    // extractor still manages to recover the truncated diagram content.
    const unclosedFence = findUnclosedFence(lines);
    if (unclosedFence) {
        diagnostics.push({
            diagram: null,
            diagramType: null,
            line: unclosedFence.line,
            column: 1,
            message: `Code fence "${unclosedFence.fence}" opened on this line is never closed.`,
            hint: 'Add a matching closing fence line so the block is well-formed markdown.',
            code: 'MD-FENCE-UNCLOSED',
            severity: 'error',
        });
    }

    blocks.forEach((block, index) => {
        const { type, errors: blockErrors } = maid.validate(block.content);
        // block.startLine is the FIRST CONTENT LINE (1-based), so relative line 1 of the
        // diagram is markdown line startLine — the offset back to absolute lines is startLine - 1.
        const absoluteErrors = maid.offsetErrors(blockErrors, block.startLine - 1);
        for (const error of absoluteErrors) {
            diagramsWithDiagnostics.add(index);
            diagnostics.push({
                diagram: index,
                diagramType: type,
                line: error.line,
                column: error.column,
                message: error.message,
                hint: error.hint ?? null,
                code: error.code ?? null,
                severity: error.severity,
            });
        }
    });

    // The gate blocks only on hard errors. Warnings (e.g. maid's sequence "create"
    // heuristics) are surfaced in the report but never fail the validation — real
    // mermaid renders them fine, and blocking on advisories would erode trust in the gate.
    const hardErrors = diagnostics.filter((diagnostic) => diagnostic.severity === 'error');
    return {
        valid: hardErrors.length === 0,
        file: options.file ?? null,
        diagramCount: blocks.length,
        diagramsWithDiagnostics: diagramsWithDiagnostics.size,
        errorCount: hardErrors.length,
        warningCount: diagnostics.length - hardErrors.length,
        errors: diagnostics,
    };
}

/**
 * CLI entry point: resolves arguments, validates the file, and writes the JSON report
 * to the stream + exit code dictated by the output contract. Guard clauses throughout —
 * no nested happy path.
 */
async function main() {
    const filePath = process.argv[2];
    if (!filePath) {
        console.error('Usage: node scripts/validateMdMermaid.mjs <file.md>');
        console.error('Validates the Mermaid diagrams of a Markdown file. Exit codes: 0 valid, 1 validation errors, 2 usage/IO error.');
        process.exit(2);
    }
    if (!existsSync(filePath)) {
        console.error(JSON.stringify({ valid: false, error: `File not found: ${filePath}` }, null, 2));
        process.exit(2);
    }

    const markdownText = readFileSync(filePath, 'utf-8');
    const maid = await loadMaid();
    const report = validateMarkdown(markdownText, maid, { file: filePath });

    if (report.errorCount > 0) {
        console.error(JSON.stringify(report, null, 2));
        process.exit(1);
    }
    const warningNote = report.warningCount > 0 ? ` (${report.warningCount} warning(s) to review)` : '';
    console.log(JSON.stringify({ valid: true, file: filePath, diagramCount: report.diagramCount, errorCount: 0, warningCount: report.warningCount, message: `All Mermaid diagrams are valid.${warningNote}` }, null, 2));
    process.exit(0);
}

// Run the CLI only when this file is the entry point — importing it (e.g. from tests)
// must never trigger process.exit().
const isMainModule = process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href;
if (isMainModule) await main();
