<!-- Issue-body template: paste as the epic issue body (label: epic).
     The issue title is the epic title; ownership (@lead authors, @prompt-engineer
     may draft only on dispatch) is governed by write-requirements/SKILL.md §1.
     Child feature issues are linked as sub-issues of this one (label: feature)
     per §0 of write-requirements/SKILL.md — GitHub tracks the parent/child
     registry, so no feature list is kept here. -->

# Description

<One-paragraph summary of the epic: what it delivers, why it exists, and the business
outcome. Reference the originating request, RFC, or session context instead of copying it.>

## Project Configuration

| Property | Value |
|---|---|
| Human-readable name | `<Epic Name>` |
| Kebab-case name | `<epic-name>` |
| Target profile(s) (select ≥ 1) | [ ] dev-lambda-go / [ ] dev-lambda-nodejs / [ ] dev-nodejs / [ ] dev-vuejs / [ ] devops-cdk |

## Variables

| Variable | Default | Source |
|---|---|---|
| `<VAR_NAME>` | `<default>` | `@github-var` |
| `<VAR_SECRET>` | — | `@github-secret` |

# Goals

- [ ] <Measurable goal 1 — command or artifact that proves it>
- [ ] <Measurable goal 2>
- [ ] <Measurable goal 3 — e.g. tests pass with ≥ 90 % coverage>

# Sub-issues

No table needed here — child feature issues are linked as sub-issues of this epic
issue (label `feature`) and GitHub's sub-issue list IS the registry. View it with
`gh api repos/{owner}/{repo}/issues/{EPIC_NUMBER}/sub_issues` or the issue sidebar.

# Acceptance Criteria

The epic is **done** when all of the following pass:

- [ ] All child feature sub-issues are closed
- [ ] <Objective, measurable criterion — exact file, command, or state>
- [ ] Validation commands exit with code 0
- [ ] All placeholder values (`<epic-name>`, etc.) replaced — zero remaining
- [ ] No committed secrets; `.env` files covered by `.gitignore`
- [ ] No open blocking bugs

# Do NOT

- <Hard prohibition 1 — e.g. leave unresolved placeholders anywhere in the repo>
- <Hard prohibition 2 — e.g. commit env files or secrets>
- <Hard prohibition 3 — e.g. skip the toolchain preflight before builds>

# Initialization Steps

## 1. <Step name>
- <Exact command or file edit>
- **CONSTRAINT**: <non-negotiable rule for this step>

## 2. <Step name>
- <Exact command or file edit>

## 3. Verify
```bash
# exact commands; every one must exit with code 0
<command-1>
<command-2>
```

# Dependencies

- <External repo, service, account, or agent this epic depends on>

# Out of Scope

- <Explicitly excluded item — prevents scope creep>

# Notes

- <Pointers to skills, agents, or prior decisions — reference files, do not copy them>
- Container/buildbox-cdk rules: see `agents/devops-docker.md`.
