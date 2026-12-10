# EZ-Workflow Skill

Reusable skill for any agent using `ez-stack` to manage the development lifecycle — branching, commits, and pull requests.

> Cross-references: `dev-bestpractices.skill.md` (universal coding standards) · `wiki-usage.skill.md` (project navigation)

---

## 1. When to Use This Skill

- Starting work on a new feature, fix, or task.
- Committing code and opening a Pull Request.
- Syncing a working branch with the latest changes from the main branch.
- Cleaning up a branch after the PR has been merged.

---

## 2. Commands and Workflow

### 2.1 Start a New Task

To begin working on a new feature from a clean base:

```
ez create <feature-name> --from main
```

Creates a new branch named `<feature-name>` branched off `main`.

### 2.2 Commit and Open a Pull Request

After making changes, stage, commit, and open a PR in a single command:

```
ez push -am "type: clear description of what was done"
```

| Argument | Purpose |
|---|---|
| `-a` | Stage all modified files |
| `-m "<message>"` | Commit message following conventional commits |
| *(default)* | Opens a Pull Request automatically |

To stage only specific files, omit `-a` and use `git add` before `ez push`.

### 2.3 Keep Your Branch Up to Date

Periodically sync your branch with the latest changes from the base branch to avoid conflicts:

```
ez sync --autostash
```

The `--autostash` flag automatically stashes any local uncommitted changes before syncing and reapplies them after.

### 2.4 Clean Up After Merge

After the Pull Request has been approved and merged, remove the local and remote branch:

```
ez delete <feature-name> --yes
```

---

## 3. Best Practices

- **Write descriptive commit messages** — follow the conventional commits format: `type: description`. Example: `feat: add user registration endpoint`.
- **Verify code before pushing** — run tests and linting before `ez push` to avoid CI failures.
- **Skip PR creation if needed** — use `ez push -am "message" --no-pr` to commit without opening a Pull Request immediately.
- **Sync frequently** — long-lived branches increase merge conflict risk. Run `ez sync --autostash` regularly.
- **Use descriptive feature names** — use kebab-case: `ez create add-login-page --from main`.

---

## 4. Typical Session Flow

```
# Start
ez create add-user-crud --from main

# Work + commit (repeat as needed)
ez push -am "feat: implement user CRUD endpoint"
ez push -am "test: add unit tests for user CRUD"

# Sync with main
ez sync --autostash

# Final push + PR
ez push -am "feat: complete user CRUD with tests"

# Clean up after merge
ez delete add-user-crud --yes
```
