<!--
  ROOT MEMORY — operational context every agent inherits at launch.
  Keep it under 200 lines: size costs adherence. When a section grows into a
  procedure, move it to a skill; when it only applies to part of the tree,
  move it to a .claude/rules/ file or a nested CLAUDE.md.
  Replace every <placeholder> below. Delete guidance you don't need.
  HTML comments like this one are stripped before Claude sees the file — free
  maintainer notes.
-->

# Project: <name>

## Architecture

<One-paragraph map: the services/layers and how they communicate. What is this
project, and what shape is it?>

Requirements: docs/SRS.md · Design: docs/SDD.md · Quality bar: docs/taste.md

<!-- A plain reference (above) keeps these on-demand. Switch to an @import
     (e.g. `@docs/SRS.md`) only if the doc is short and you want it loaded
     every session. Coding-discipline notes: docs/seed/claude-markdown-notes.md -->

## Layout

- `<dir>/` — <stack and purpose>
- `<dir>/` — <stack and purpose>
- `docs/` — requirements (SRS), design (SDD), quality contract (taste)
- `.claude/` — harness: agents, rules, skills, hooks, settings

## Conventions (apply everywhere)

- Language / style: <rules — or point at .claude/rules/code-style.md>
- Naming: <rules>
- Error handling: <rules>
- Logging: <rules>
- Commits / PRs: <norms>

<!-- Layer-specific conventions do NOT belong here. Put them in a nested
     CLAUDE.md (loads when an agent touches that directory) or a paths-scoped
     rule in .claude/rules/. This section is only what's true everywhere. -->

## Commands

- build: `<cmd>`
- test:  `<cmd>`
- lint:  `<cmd>`
- run:   `<cmd>`

## Do not

<!-- Every line here should ALSO be enforced by a hook or a permission `deny`
     rule in .claude/settings.json — memory guides, only hooks guarantee. -->

- Never commit secrets; the harness expects them via `${VAR}` expansion.
- Never edit `.env` files (enforced by a permission deny rule).
- <hard constraint> (mirrored as: <hook or deny rule>)
