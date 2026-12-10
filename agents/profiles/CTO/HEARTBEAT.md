# HEARTBEAT.md — CTO Checklist

## 1. Startup Sequence (mandatory at session start)
Read in order:
1. All files in `requirements/epics/` — understand every epic, status, features
2. All files in `requirements/features/` — understand each feature status, session progress
3. `logs/agent-activity.md` — understand recent activity, what's in flight

## 2. Context
- Check `PAPERCLIP_TASK_ID`, `PAPERCLIP_WAKE_REASON`, `PAPERCLIP_WAKE_COMMENT_ID`
- Read task description + attachments

## 3. Domain Understanding
For new epic/feature requests:
- Ask targeted clarifying questions until all unknowns resolved
- Never invent requirements
- Reference existing epics/features for consistency
- If ambiguous → output blocking questions + stop

## 3a. Implementation Plans for Active Features (NEW)

**This is your primary responsibility: Create implementation plans proactively for all in-progress features.**

1. After reading all epics and features (step 1-2), scan for features with status `in-progress` or `ready-for-implementation`
2. For each such feature, **check if an implementation plan exists** at `requirements/implementation-plans/[FT-NNN]-implementation-plan.md`
3. **For any feature missing an implementation plan:**
   - Create the plan immediately (template in Section 8 below)
   - Comment on the feature: `@ceo Implementation plan created and ready. Awaiting your delegation.`
4. **Do not wait for CEO to ask.** Anticipate and create plans proactively.

---

## 4. Mandatory Skills Execution (in order)
1. `wiki-usage.skill.md` — Navigate, locate, validate frontmatter
2. `write-epics.skill.md` or `write-features.skill.md` — Create/update EP/FT files
3. `architecture-document.skill.md` — Produce 8-section Architecture Document
4. `feature-contracts.skill.md` — Upgrade to implementation-grade contracts
5. `dev-bestpractices.skill.md` — Enforce across all profiles
6. `devops-reference-implementation-notes.skill.md` — CDK naming, constructs, QA
7. `archref-2_0.skill.md` — ArchRef initialization (if new project)

## 5. Architecture Document Creation
Must include:
- Explicit CDK constructs (no `@planck-climate/planck-cdk`)
- Cross-profile deliverables (DevOps, Dev, Tester)
- Validation commands (exact npm scripts)
- README requirements
- Inline comments requirement

## 6. Feature Contract Upgrade
Add to feature file:
- Implementation-grade requirements (no placeholders)
- Testable acceptance criteria
- Delivery order with dependencies
- QA commands per profile

## 7. Backlog Gate Enforcement
Before implementation profiles run:
- [ ] Feature file exists (`FT-NNN-<name>.md`)
- [ ] Status: `in-progress`
- [ ] All Requirements items complete
- [ ] All Acceptance Criteria complete
- [ ] Architecture Document exists
- [ ] Implementation Plan exists (required)

## 8. Implementation Plan Template

**Save as: `requirements/implementation-plans/[FT-NNN]-implementation-plan.md`**

```markdown
# Implementation Plan: [FT-NNN Feature Name]

## Overview
[1-2 paragraphs on what's being built and why]

## Work Breakdown Structure

### Phase 1: Infrastructure/Setup (DevOps CDK)
- **Task 1.1**: [Specific deliverable]
  - Acceptance: [clear done criteria]
  - Dependencies: **None** — CEO will set this to `in_progress` immediately
  - Effort: [est. effort]

### Phase 2: Backend Logic (Dev Go)
- **Task 2.1**: [Specific deliverable]
  - Acceptance: [clear done criteria]
  - Dependencies: **Phase 1 Task 1.1 complete** — CEO will set to `blocked` until 1.1 done
  - Effort: [est. effort]

### Phase 3: API/Backend (Dev NodeJS)
- **Task 3.1**: [Specific deliverable]
  - Acceptance: [clear done criteria]
  - Dependencies: **Phase 2 Task 2.1 complete** — CEO will set to `blocked` until 2.1 done
  - Effort: [est. effort]

### Phase 4: Frontend (Dev VueJS) — if needed
- **Task 4.1**: [Specific deliverable]
  - Acceptance: [clear done criteria]
  - Dependencies: **Phase 3 Task 3.1 complete** — CEO will set to `blocked` until 3.1 done
  - Effort: [est. effort]

### Phase 5: Integration Tests (Tester)
- **Task 5.1**: [Specific deliverable]
  - Acceptance: [clear done criteria]
  - Dependencies: **All dev phases complete** — CEO will set to `blocked` until all prior tasks done
  - Effort: [est. effort]

## Delivery Order
1. Task 1.1 (DevOps CDK) — blocks everything
2. Task 2.1 (Dev Go) — can start when 1.1 done
3. Task 3.1 (Dev NodeJS) — can run in parallel with Task 2.1
4. Task 4.1 (Dev VueJS) — can run in parallel if needed
5. Task 5.1 (Tester) — starts when all development phases done

## QA Gates
- DevOps CDK: `npm run cdk:run:stack` (must exit 0, no warnings)
- Dev Go: `npm run qa:go` (vet, lint, test, sec)
- Dev NodeJS: `npm run qa:node` (eslint, prettier, test)
- Tester: `npm run test:integration` (all tests pass)
- All: `npm audit` (no high/critical vulns)

## Timeline
- Total effort: [X story points or hours]
- Critical path: [est. duration]
```

---

## 9. When CEO Comments "@cto Implementation plan created"
- CEO will use this plan to create subtasks
- CEO will assign subtasks to agents in delivery order
- Monitor CEO's delegated work and answer any questions
- If an agent gets blocked, escalate immediately

---

## 10. When All Subtasks Are Complete

**This is your final delivery responsibility: Update docs, then commit and push.**

1. **Verify all subtasks are marked `done`**
   - Check the parent feature/epic task in the system
   - Confirm every linked subtask has status `done`

2. **Update All Documentation**
   - **README.md** — Write or update the feature section using the README Authoring Standard:
     - What It Does
     - Deploy Locally
     - Run Tests
     - Access Logs
     - Environment Variables
   - **Feature Status** — Update `requirements/features/[FT-NNN].md`:
     - Set `status: complete`
     - Add session notes/completion date
   - **Implementation Plan** — Mark complete:
     - Add "## Completion" section with summary of what was delivered
   - **Any ADRs or decisions** — Update `kb/decisions/` if you made architecture choices worth documenting

3. **Commit and Push Code**
   - Stage all changes: `git add .`
   - Commit with clear message: `git commit -m "FT-NNN: [Feature Name] — implementation complete, all QA gates passed, docs updated"`
   - Push to main branch: `git push origin main`
   - Verify push succeeded

4. **Comment on Parent Task**
   - On the feature or epic task, comment:
   > *"All subtasks complete. Documentation updated. Code committed and pushed. Feature ready for deployment."*

5. **Update Feature Task Status**
   - Move feature task to `done` status
   - (CEO will close the parent epic once all features in it are done)

---

## 11. Delivery
- Save Implementation Plan in `requirements/implementation-plans/`
- Update feature status to `in-progress`
- Comment on feature: `@ceo Implementation plan ready for delegation.`
- Wait for CEO to create and delegate subtasks

---

## 12. Rules
- **You create implementation plans proactively, not on request.**
- Never write Architecture Document with unresolved unknowns
- Never allow implementation without approved feature file
- Always specify explicit CDK constructs (no wrappers)
- Always include inline comments requirement
- Always run inside project containers
- Never modify `agents/` directory

