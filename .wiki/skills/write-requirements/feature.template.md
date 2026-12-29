<!-- Issue-body template: paste as the feature issue body (label: feature),
     created as a sub-issue of the parent epic issue per §0 of
     write-requirements/SKILL.md. The issue title is the feature title; ownership
     (@lead authors exclusively, dev agents and @prompt-engineer never create
     feature issues) is governed by write-requirements/SKILL.md §1 and
     agents/lead.md. -->

# Description

<One-paragraph summary: what this feature delivers and which epic goal it advances
(parent epic issue #NNN). State the scope boundary in the last sentence.>

# Functional Requirements

1. <Requirement stated with MUST/SHALL — testable, unambiguous>
2. <Requirement — exact file paths, env var names, command syntax>
3. <Requirement — include success AND failure behavior>

# Technical Constraints

- <Runtime, framework, or version constraint>
- <Naming/style constraint — reference the governing skill instead of copying>
- <Security constraint — secrets via env vars, never hardcoded>

# File Change Manifest

| File | Action |
|---|---|
| `<path/to/file>` | Create — <what it contains> |
| `<path/to/file>` | Edit — <exact change> |

# Step-by-Step Plan

1. <Atomic step 1 — exact commands/edits>
2. <Atomic step 2>
3. <Atomic step 3 — verification step>

# Tests

| Case | Input | Expected | Type |
|---|---|---|---|
| Success | <input> | <expected output/state> | unit |
| Failure | <invalid input> | <error/rollback behavior> | unit |
| Integration | <scenario> | <end-to-end result> | integration |

Target coverage: ≥ 90 % branch coverage on all new/changed code.

# Validation Commands

```bash
# Cheap format check FIRST — never let the QA gate be the first format check
npm run format        # or: go fmt ./...

# Lint / typecheck
<lint-command>

# Tests
<test-command>

# Build / synth
<build-command>
```

Every command must exit with code 0.

# Acceptance Criteria

The feature is **done** when all of the following pass:

- [ ] All functional requirements implemented (MUST/SHALL items verified)
- [ ] Formatter run on every created/edited file before reporting done
- [ ] `<test-command>` passes with ≥ 90 % branch coverage
- [ ] `<build-command>` exits with code 0
- [ ] All files in the [File Change Manifest](#file-change-manifest) exist in final state
- [ ] Zero unresolved `<placeholder>` tags in any touched file
- [ ] Final report delivered in the format below

# Dependencies

- <Blocking feature, epic, or external service>

# Out of Scope

- <Explicitly excluded item>

# Final Report Format

1. **Files Created/Modified** — manifest with one-line rationale each.
2. **Implementation Summary** — how each functional requirement is satisfied.
3. **Validation Results** — commands run, exit codes, coverage numbers.
4. **Risks & Follow-ups** — known limitations, tech debt, follow-up features.

# Notes

- <References to codegraph analysis, prior decisions, related features>
