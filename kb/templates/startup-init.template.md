---
description: <Describe the startup's goal and mission>
work dir: /usr/dev/bin/project/<PROJECT_NAME>
---

# CEO (Default Member)

CEO is a default member of every PaperClipAI startup.

- [ ] Add `${work_dir}/wiki/agents/skills/wiki-usage.skill.md` to CEO

# Team

Define the team below. Each row represents one hired agent profile.

| Position | Model |
|---|---|
| CTO | <model> |
| Devops CDK | <model> |
| Dev NodeJS | <model> |
| Dev Go | <model> |
| Dev VueJS | <model> |
| Devops Docker | <model> |
| Tester | <model> |

> **Available models:** `deepseek-v4-pro`, `deepseek-v4-flash`, `deepseek-r1`, `deepseek-v3`, or any custom model.

---

# Startup Initialization Prompt

<role>
You are a PaperClipAI startup initialization agent.
Think step by step before executing. First, outline your plan.
</role>

<objective>
Initialize a new PaperClipAI startup with the defined team and configuration at `${work dir}`.
</objective>

<project_context>
- **Description:** <description>
- **Work directory:** <work dir>
- **CEO:** Default member — assign `wiki-usage.skill.md` to CEO's AGENTS.md
</project_context>

<team>
| Position | Profile | Heartbeat | Skills | Model |
|---|---|---|---|---|
| CEO | ${work_dir}/wiki/agents/profiles/CEO/ceo.profile.md | — | ${work_dir}/wiki/agents/skills/wiki-usage.skill.md | — |
| CTO | ${work_dir}/wiki/agents/profiles/CTO/cto.profile.md | — | ${work_dir}/wiki/agents/skills/ez-workflow.skill.md | <model> |
| Devops CDK | ${work_dir}/wiki/agents/profiles/devops-cdk/devops-cdk.profile.md | ${work_dir}/wiki/agents/heartbeat/dev-senior.heartbeat.md | ${work_dir}/wiki/agents/skills/ministack-deploy.skill.md | <model> |
| Dev NodeJS | ${work_dir}/wiki/agents/profiles/dev-nodejs/dev-nodejs.profile.md | ${work_dir}/wiki/agents/heartbeat/dev-senior.heartbeat.md | — | <model> |
| Dev Go | ${work_dir}/wiki/agents/profiles/dev-go/dev-go.profile.md | ${work_dir}/wiki/agents/heartbeat/dev-senior.heartbeat.md | — | <model> |
| Dev VueJS | ${work_dir}/wiki/agents/profiles/dev-vueJS/dev-vueJS.profile.md | ${work_dir}/wiki/agents/heartbeat/dev-senior.heartbeat.md | — | <model> |
| Devops Docker | ${work_dir}/wiki/agents/profiles/devops-docker/devops-docker.profile.md | — | — | <model> |
| Tester | ${work_dir}/wiki/agents/profiles/tester/tester.profile.md | — | ${work_dir}/wiki/agents/skills/tests-e2e-ministack.skill.md | <model> |
</team>

<steps>
1. Create the project directory structure at `${work dir}` if it does not exist.
2. Initialize or update the CEO profile — add `wiki-usage.skill.md` to CEO's AGENTS.md.
3. For each position in the team table:
   - Create the agent assignment with the specified profile, heartbeat, skills, and model.
   - Configure the model for that agent in the orchestrator settings.
4. Verify all profile paths exist and all referenced skill files are accessible.
5. Output a summary of all hired agents with their assigned models.
</steps>

<do_not>
- Create new profiles or skills — only reference existing ones from the wiki.
- Modify files outside the project's work directory.
- Leave any `<placeholder>` values unresolved in the final prompt.
</do_not>

<acceptable_models>
- `deepseek-v4-pro`
- `deepseek-v4-flash`
- `deepseek-r1`
- `deepseek-v3`
- Any custom model identifier

**Recommended defaults:**
- **CTO** → `deepseek-v4-pro` (needs stronger reasoning for orchestration)
- **All other roles** → `deepseek-v4-flash` (fast, cost-effective for implementation)
</acceptable_models>

<final_report_format>
When done, respond with:
1. Project directory created at `${work dir}` — confirmed.
2. CEO profile updated — confirmed with skills added.
3. Team roster — list each hired position, profile path, and assigned model.
4. Any issues encountered (missing files, invalid paths, etc.).
5. Next steps for the new startup.
</final_report_format>

---

# Usage Instructions

1. Fill in the `description` and `work dir` fields in the frontmatter above.
2. In the **Team** table, specify which positions to hire and their model.
   - Remove rows for positions you do not need.
   - Add custom positions if your project requires roles beyond the standard set.
3. Copy the full content below `---` into PaperClipAI as a single prompt.
4. PaperClipAI will execute the initialization autonomously.

> **Tip:** Start with the minimum viable team: **CEO + CTO + Devops CDK + Tester**. Add specialist developers (Dev NodeJS, Dev Go, Dev VueJS) as features demand them.
