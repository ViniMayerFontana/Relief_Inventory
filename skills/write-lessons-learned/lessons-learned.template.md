<!-- Issue-body template: paste as the lessons-learned issue body (label:
     lesson-learned), created as a sub-issue of the parent epic issue per §0 of
     write-requirements/SKILL.md. The issue title is the retrospective title;
     ownership (@lead authors/owns it, @tech-leader may draft on dispatch, lead
     reviews and signs off) is governed by write-lessons-learned/SKILL.md §2. -->

# Executive Summary

<!-- MANDATORY, FIRST — topics of the lessons learned, succinct/objective/direct
     (de forma suscinta e objetiva e direta). One line per lesson: rule title + the
     rule itself. No narrative, no evidence detail here — the detailed versions live
     in # Lessons Learned and # Findings. A reader gets every takeaway from this
     section alone. -->

- <Rule title> — <the rule, one direct sentence>
- <Rule title> — <the rule, one direct sentence>

# Description

<One-paragraph summary of the retrospective: which epic/feature/milestone this covers,
when it ran, and who participated. Link the source epic issue (#NNN) instead of
retelling it.>

# What Went Well

1. <Practice or decision that worked — with concrete evidence (metric, command, artifact)>
2. <Practice or decision that worked>
3. <Practice or decision that worked>

# What Went Wrong

| # | Issue | Impact | Root Cause | Detected By |
|---|---|---|---|---|
| 1 | <what failed> | <delay/bugs/rework> | <actual cause, not symptom> | <QA gate / review / runtime> |
| 2 | <what failed> | <impact> | <cause> | <detected by> |

# Lessons Learned

1. **<Short rule title>** — <the lesson, stated as an actionable rule>.
   Evidence: <issue # / error / incident from What Went Wrong>.
2. **<Short rule title>** — <lesson>.
   Evidence: <evidence>.
3. **<Short rule title>** — <lesson>.
   Evidence: <evidence>.

# Findings

Findings are separated into two sections by the artifact the fix lands in:

- `## Code Changes` — the fix lands in code, scripts, manifests, configs, or docs
  (repo artifacts; no agent behavior changes). Usually mechanical or a dev-agent task.
  These findings stay in THIS lessons-learned issue.
- `## Agent Changes` — the fix lands in agent profiles, skills, or orchestration
  rules (changes what an agent must do). A finding needing both goes here, listing
  the code artifact in its `<files>`.

  **Agent Changes findings are extracted into a SEPARATE lessons-learned issue**
  (label `lesson-learned`, sub-issue of the same epic). The separate issue's
  Executive Summary lists only the agent rules; its Findings section contains only
  `## Agent Changes` entries. Link the two issues in `# Related Issues` below.

Every finding follows the lessons-learned output contract (§4a of
`skills/prompt-engineering/SKILL.md`) so each one converts 1:1 into a feature
sub-issue without edits — placed under exactly one section (rule 5 of §post_epic_review
in `lead.md`), type + horizon classified (rule 7), agent assigned (rule 6), and the
whole finding sealed with paths, binary criteria, and validation commands (rule 8):

```
### F-X<anchor> — <title> (fix|improvement, this-feature|next-features)

<agent-to-update>: none | all | <specific-agent-id>
<files>: exact repo paths the finding touches
<acceptance-criteria>: binary checkboxes, each independently verifiable
<validation-commands>: exact commands proving each criterion
```

- `<agent-to-update>: all` = inline the rule into every agent profile (DSH
  self-contained pattern: shared knowledge is copied, not referenced).
- `none` = mechanical/environmental fix; no agent behavior changes.

## Code Changes

```
### F-X<anchor> — <title> (fix|improvement, this-feature|next-features)
<contract per the block above>
```

## Agent Changes

```
### F-X<anchor> — <title> (fix|improvement, this-feature|next-features)
<contract per the block above>
```

# Related Issues

| Issue | Kind | Link |
|---|---|---|
| <this issue number> | Lessons Learned — code / project improvements | #NNN |
| <separate issue number> | Lessons Learned — agent updates | #NNN |

The agent-updates issue is created as a separate sub-issue of the same epic and
cross-referenced here. Do not merge agent findings into the code-improvements issue.

# Actions

| # | Action | Owner | Target | Status |
|---|---|---|---|---|
| 1 | <concrete change — file, process, or agent instruction> | <profile/agent> | YYYY-MM-DD | backlog |
| 2 | <concrete change> | <profile/agent> | YYYY-MM-DD | backlog |

# Codify

Turn each durable lesson into a permanent instruction — reference, do not copy:

- [ ] Update agent profile(s): `agents/<agent>.md` (<which section: do_not, validation_commands, etc.>)
- [ ] Update skill(s): `profiles/*/skills/<skill>.md`
- [ ] Update template(s): `kb/templates/<template>.md`
- [ ] Add regression test or QA gate: <where>

# Metrics (optional)

| Metric | Before | After | Target |
|---|---|---|---|
| <e.g. QA gate cycles per feature> | <n> | — | <n> |

# Do NOT

- Record vague lessons ("communicate better") — every lesson must be an actionable rule with evidence
- Blame individuals — analyze process and tooling, not people
- Close this document with open Actions — all actions must be dispatched or explicitly deferred

# Notes

- <Links to session context, related lessons-learned files, incident logs>
