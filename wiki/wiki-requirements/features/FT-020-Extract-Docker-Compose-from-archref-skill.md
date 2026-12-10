---
id: FT-020
title: Extract Docker Compose documentation from archref-2_0.skill.md into docker-dockerfile.skill.md
status: backlog
epic: EP-005
assignee: prompt-engineer
created: 2026-06-19
updated: 2026-06-19
tags: [cleanup, archref, docker, compose]
---

# Description

The `archref-2_0.skill.md` currently includes extensive Docker Compose documentation as part of the default project template. Per ArchRef 2.0 principles, Docker Compose should be opt-in — only set up when the user explicitly asks for it. This feature extracts all Docker Compose content from `archref-2_0.skill.md` into the dedicated `docker-dockerfile.skill.md`, and replaces it with a brief reference directing users to the Docker skill when needed.

# Requirements

- Remove the following sections from `agents/skills/archref-2_0.skill.md`:
  - Section 1.1 "Container Naming Convention" (docker-compose.yaml related)
  - Section 1.2 "Package JSON Synchronization"
  - The entire "Docker Development Environment" section (Docker Services, Docker Configuration, Docker Commands, PaperClipAI Container)
  - The "Why Use Docker?" section
  - The "For AI Agents: Always start all services with npm run docker:up..." paragraph
  - Security Consideration #12 about docker-compose.yml
- Add a brief note in `archref-2_0.skill.md` that Docker Compose setup is available on demand in `docker-dockerfile.skill.md`.
- Preserve the MiniStack access curl examples and the MiniStack Services list (these are not Docker Compose specific).
- Update the Project Structure tree to remove `Docker-compose.yml` and `docker.env` from the default template.
- Add the extracted Docker Compose content into `agents/skills/docker-dockerfile.skill.md` as a new section.

# Acceptance Criteria

- [ ] `archref-2_0.skill.md` contains no Docker Compose service definitions, compose commands, or PaperClipAI container instructions
- [ ] `archref-2_0.skill.md` has a brief reference note linking to `docker-dockerfile.skill.md` for Docker Compose
- [ ] `docker-dockerfile.skill.md` contains the ArchRef 2.0 Docker Compose reference content
- [ ] MiniStack access examples (curl) and MiniStack Services list remain in `archref-2_0.skill.md`

# Dependencies

- FT-016 (removes PAPERCLIP reference from the PaperClipAI section being moved)

