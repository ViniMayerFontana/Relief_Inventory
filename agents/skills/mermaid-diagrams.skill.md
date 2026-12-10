# Mermaid Diagrams Skill

Reusable skill for any agent **writing** or **reading** Mermaid diagrams in markdown files.

> **MANDATORY**: Whenever a graph, flow, sequence, state machine, or any visual explanation
> is needed in a markdown file, it MUST be written as a ` ```mermaid ` fenced code block.
> **Never use ASCII art or image files** when Mermaid can express the same concept.
> Every file containing diagrams MUST pass the validation gate (§4) before delivery.

---

## 1. Entry Point

Read in order before any diagram work:

| # | Resource | Purpose |
|---|---|---|
| 1 | This skill | Writing rules (§2), reading algorithm (§3), validation gate (§4) |
| 2 | `scripts/validateMdMermaid.mjs` | The validator CLI — source of truth for the output contract |
| 3 | `scripts/README.md` | Validator usage, JSON contract, exit codes, known quirks |

---

## 2. Writing Mermaid Diagrams

### 2.1 Syntax Rules

1. **Fenced blocks only** — every diagram lives inside a ` ```mermaid ` fence (3+ backticks),
   closed by a matching fence line. An unclosed fence hides the diagram from validation.
2. **One diagram type per block** — declare it on the first line (`flowchart TD`, `sequenceDiagram`, ...).
3. **Node ids are alphanumeric** — use quoted labels for text with spaces or special characters:
   `A["API Gateway<br/>(Authorizer)"]`.
4. **Escape or quote reserved words** — some words are reserved per diagram type (see §5 quirks).
   If a label triggers a parser error, quote the label or reword it.
5. **Keep diagrams readable** — one responsibility per diagram; split a diagram that mixes
   system views. Use `<br/>` for line breaks inside labels.
6. **Direction and semantics** — `TD` for top-down dependencies, `LR` for pipelines/requests,
   `sequenceDiagram` for interactions between participants over time.

### 2.2 Diagram Type Selection

| Concept to express | Diagram type | Declared as |
|---|---|---|
| Decision flow, processing pipeline | Flowchart | `flowchart TD` / `graph LR` |
| Interactions between services/actors over time | Sequence | `sequenceDiagram` |
| Component states, lifecycle transitions | State | `stateDiagram-v2` |
| Class/construct relationships | Class | `classDiagram` |
| Data model, table relations | ER | `erDiagram` |
| Proportions/percentages | Pie | `pie` |

### 2.3 File Placement

- Architecture/concept diagrams: `kb/concepts/<slug>.md` (or a shared `.mermaid` file referenced
  by the markdown, as in `kb/concepts/archref-sequence-diagram.mermaid`).
- Feature/epic flow diagrams: inline in the `{requirements_dir}` feature file (§1 of
  `wiki-usage.skill.md` for the directory rules).
- API documentation: inline in `README.md` / `specs/` following `openapi-spec.skill.md` §6.

---

## 3. Reading Mermaid Diagrams

When a task requires understanding diagrams in an existing markdown file:

1. **Locate** — scan the file for ` ```mermaid ` opening fences (grep for ```` ```mermaid ````).
2. **Read the declaration line** — the first line of the block selects the diagram type
   (see §2.2 table) and determines how to interpret arrows/labels.
3. **Interpret by type**:
   - Flowchart: nodes = steps/components, edge labels = conditions/transitions.
   - Sequence: participants = services/actors, `->>` = request, `-->>` = response.
   - State: rounded boxes = states, arrows = transitions guarded by labels.
4. **Trust the validation status** — if the file passes the §4 gate, the syntax is valid;
   focus interpretation on semantics, not syntax.

---

## 4. Validation Gate (MANDATORY)

> **Execute before finalizing ANY markdown file that contains diagrams.**
> A file with diagrams that has not passed this gate is not complete.

### 4.1 Command

Run from the repository root:

```bash
node scripts/validateMdMermaid.mjs <file.md>
```

The script validates every ` ```mermaid ` block in the file and reports errors with
**absolute markdown line numbers**.

### 4.2 Output Contract

| Exit code | Meaning | Output |
|---|---|---|
| `0` | Valid — no hard errors (warnings may exist) | JSON on stdout |
| `1` | Hard validation errors | JSON report on **stderr** — read it and act |
| `2` | Usage/IO error (missing arg, file not found, library unavailable) | Message/JSON on stderr |

> **Warnings are non-blocking**: the report lists every diagnostic with its `severity`.
> Only `severity: "error"` fails the gate. Review warnings and reword when trivial
> (see §5 quirks), but a warnings-only file passes.

Diagnostic objects carry: `line` (absolute markdown line), `column`, `message`, `hint`,
`code`, `severity`, `diagram` (0-based index of the block), `diagramType`.

### 4.3 Fix Workflow

```mermaid
flowchart TD
    A["Run: node scripts/validateMdMermaid.mjs <file.md>"] --> B{"Exit code?"}
    B -->|0| C{"warningCount > 0?"}
    C -->|No| D["Gate passed — proceed"]
    C -->|Yes| E["Review warnings; reword when trivial"]
    B -->|1| F["Read JSON report on stderr"]
    B -->|2| G["Fix invocation or environment"]
    F --> H["Go to reported absolute line"]
    H --> I["Fix syntax (apply hint; see quirks)"]
    I --> A
    E --> A
    G --> A
```

Step-by-step:

1. Run: `node scripts/validateMdMermaid.mjs <file.md>`
2. Exit `0` → gate passed, proceed.
3. Exit `1` → for each error in the JSON report (stderr):
   - Go to the reported `line` in the markdown file.
   - Fix the syntax (apply `hint` when present; see §5 quirks).
   - Re-run the validator.
4. Exit `2` → fix the invocation or the environment (`MAID_ROOT`, global install), then re-run.
5. Repeat until exit `0`. Never finalize with exit `1` or `2`.

### 4.4 Prohibited Alternatives

| Tool | Status |
|---|---|
| `mermaid-diagram-validator` MCP tool | **DO NOT USE** — hangs in this workspace |
| `mermaid-diagram-preview` MCP tool | **DO NOT USE** — hangs in this workspace |
| Manual visual inspection only | **NOT SUFFICIENT** — the script gate is mandatory |

`scripts/validateMdMermaid.mjs` (backed by the globally installed `@probelabs/maid`) is the
only approved validation path.

---

## 5. Known Quirks

| Symptom | Cause | Fix |
|---|---|---|
| `sequenceDiagram` parser error near the word `properties` | `properties` is a reserved token in maid's sequence grammar | Quote the message text (`A->>B: "Validate properties here"`) or reword (`Validate attributes ...`) |
| `sequenceDiagram` warning `SE-CREATE-NO-CREATING-MESSAGE` on a message like `Create stacks` | maid's actor-creation heuristic reads `Create <noun>` as actor creation | Reword (`Instantiate stacks`, `Create the stacks`) — warnings are non-blocking but rewording keeps reports clean |
| Diagram reported with `MD-FENCE-UNCLOSED` | Opening fence never closed | Add the closing fence line |
| Error line points to text *before* the diagram | Errors are absolute markdown lines, not block-relative | Go to the absolute line in the file, not the Nth line of the block |
| `Unable to load @probelabs/maid` | Global package missing or resolution failed | `npm i -g @probelabs/maid`, or set `MAID_ROOT` to a directory containing the package |

---

## 6. Quality Checklist

- [ ] Every diagram is a ` ```mermaid ` fenced block — no ASCII art, no image files.
- [ ] Diagram type matches the concept being expressed (§2.2).
- [ ] `node scripts/validateMdMermaid.mjs <file.md>` exits `0` on every touched file.
- [ ] Diagram has one responsibility; split mixed views.
- [ ] Labels quoted when they contain spaces/special characters/reserved words.
- [ ] No MCP mermaid tools were used (§4.4).
