---
name: create-team
version: 1.0.0
description: @lead creates a project team from team.template.json — bootstrap procedure (copy to .context/team.json, pick profiles, set models/providers), entry schema (id, description, provider, model, permissionMode, allowDelegation, instructions), precedence rules over the default agents/ registry, and team validation on startup.
source: custom (from the since-moved team.template.json + lead.md §team_structure/§team_validation + default agents/ registry schema)
---

# Create Team Skill

**Purpose**: @lead assembles the agent team for a downstream project. The default
registry is the `agents/` directory (one self-contained profile per role); a
project-specific team is `.context/team.json`.
Project-specific configuration takes precedence.

## 1. Template

Start from [`team.template.json`](./team.template.json) — the single source of truth for
structure. Copy it to **`.context/team.json`** and customize; never edit the template
for project needs. If `.context/` doesn't exist yet, create the full layout first
(`skills/context-usage/SKILL.md` §4).

## 2. Entry Schema

Each entry in `agents` MUST have every field:

| Field | Rule |
|---|---|
| `id` | kebab-case role id, unique in the team (e.g. `lead`, `dev-lambda-go`) |
| `description` | one sentence, what the role does in THIS project |
| `provider` | harness provider id (e.g. `zai`) |
| `model` | model for the role — match the profile's frontmatter `model:` |
| `permissionMode` | `acceptEdits` for dev roles; `default` only with user approval |
| `allowDelegation` | `true` only for orchestrators (lead, prompt-engineer); dev agents are leaf workers |
| `instructions` | path to the agent profile — point into the wiki checkout (`agents/<role>.md`) or the local profile dir; the path must resolve |

## 3. Bootstrap Procedure (@lead)

1. **Read the project**: README + requirements to determine which roles the project needs
   (e.g. a Vue-only project doesn't need dev-lambda-go).
2. **Start from the template**: copy `team.template.json` → `.context/team.json`.
3. **Select roles**: keep `lead` + `prompt-engineer` always; add the dev/tester roles the
   work breakdown requires (delivery order: devops-cdk → dev-lambda-go/dev-lambda-nodejs
   → dev-nodejs → dev-vuejs → tester).
4. **Point `instructions`**: each entry's path must resolve from the project root —
   wiki profiles (`agents/<role>.md`) or project-local copies; verify with a file check.
5. **Match models**: use each profile's frontmatter `model:` value.
6. **Validate**: every entry has all schema fields, ids unique, paths exist, at least
   lead + one worker. Then confirm the team with the user before routing work.

## 4. Precedence & Loading

1. Default: load agents from the `agents/` directory (one profile per role).
2. If `.context/team.json` exists, load and merge it — **project settings take
   precedence** over the default registry.
3. Never create an agents registry file inside `.context/` — the project team file is
   always named `team.json` (`skills/context-usage/SKILL.md` §6).
4. Keep downstream `team.json` entries structurally identical to the profile
   frontmatter (`role:`, `model:`) and the `team.template.json` schema
   so the same validation checks apply to both.

## 5. Team Validation (@lead, on startup)

Before routing any work:

1. Resolve the team: `.context/team.json` if present, else the default `agents/`
   registry.
2. Verify every registered role exists as a configured agent in the workspace and its
   model matches the entry.
3. All present and configured → confirm "✓ Team is ready. Proceeding with work routing."
4. Any missing/mismatched → display the affected entries and ask the user to confirm or
   fix the team structure; wait for confirmation before proceeding.
5. Store the validation result so it isn't re-checked every turn unless explicitly asked.

## 6. Maintenance

- Team composition changes (new role, model change) → update `.context/team.json` and
  bump nothing else; `session_context.md` notes the change as a decision.
- Do NOT rename or split `team.json`; do not duplicate the registry inside `.context/`.
