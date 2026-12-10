# scripts/ — Workspace Automation Scripts

## validateMdMermaid.mjs — Markdown Mermaid Validator

Validates a Markdown file and reports errors, with special focus on the **Mermaid diagrams**
declared inside ` ```mermaid ` fenced code blocks. Powered by [`@probelabs/maid`](https://github.com/probelabs/maid)
(used globally, v0.0.29+).

### What it checks

- Every ` ```mermaid ` fenced diagram (flowchart, sequence, class, state, pie) via maid's grammar validators.
- **Unclosed code fences** (`MD-FENCE-UNCLOSED`) — a broken fence can hide a diagram from validation.
- Error lines are reported as **absolute Markdown line numbers**, ready for direct navigation/fixing.

### Usage

```bash
node scripts/validateMdMermaid.mjs <file.md>
```

| Exit code | Meaning | Output |
|---|---|---|
| `0` | Valid — no hard errors (warnings may exist) | JSON report on **stdout** |
| `1` | Hard validation errors found | JSON report on **stderr** (machine-readable, for AI agents to act on) |
| `2` | Usage or I/O error (missing arg, file not found, maid unavailable) | Message/JSON on **stderr** |

> The gate blocks only on `severity: "error"` diagnostics. Warnings (e.g. maid's sequence
> `create`-heuristic) are listed in the report with their `severity` but never fail the run —
> review and reword them when trivial, but they do not block delivery.

### Output contract

Success:

```json
{ "valid": true, "file": "doc.md", "diagramCount": 2, "errorCount": 0, "warningCount": 0, "message": "All Mermaid diagrams are valid." }
```

Failure (stderr):

```json
{
  "valid": false,
  "file": "doc.md",
  "diagramCount": 1,
  "diagramsWithDiagnostics": 1,
  "errorCount": 1,
  "warningCount": 0,
  "errors": [
    {
      "diagram": 0,
      "diagramType": "flowchart",
      "line": 7,
      "column": 26,
      "message": "Unclosed '{'. Add a matching '}'.",
      "hint": "Example: C{Decision}",
      "code": "FL-NODE-UNCLOSED-BRACKET",
      "severity": "error"
    }
  ]
}
```

`errors` carries **all** diagnostics; each entry's `severity` distinguishes hard errors
(`error`, gate-blocking) from advisories (`warning`, non-blocking).

### Library resolution

The script resolves `@probelabs/maid` in this order:

1. Bare import — works if maid is installed in the consuming project's `node_modules`.
2. `MAID_ROOT` env var — a directory containing `@probelabs/maid` (useful in containers).
3. `npm root -g` — the global installation (default on this machine).

If none work: `npm i -g @probelabs/maid`.

### Tests

Zero-dependency suite using the Node built-in runner (16 tests: unit + spawned-CLI integration):

```bash
node --test scripts/validateMdMermaid.test.mjs
```

### Known maid quirks

- In `sequenceDiagram` messages, the word `properties` is reserved by maid's grammar.
  Quoting the message text (e.g. `A->>B: "Validate properties here"`) or rewording avoids the error.
- In `sequenceDiagram`, a message starting with `Create`/`create` followed by a noun
  (e.g. `Create stacks`) triggers maid's actor-creation heuristic, emitting a **warning**
  (`SE-CREATE-NO-CREATING-MESSAGE`). Reword (`Instantiate stacks`) to silence it.

### Dev plan

See [`requirements/implementation-plans/dev-plan-validate-md-mermaid.md`](../requirements/implementation-plans/dev-plan-validate-md-mermaid.md).
