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

## Agent invocation and delegation

<!-- Full treatment: docs/seed/agent-harness.md → "Agent invocation and delegation". -->

Two ways a worker runs. **Implicit** — the orchestrator matches an agent's
`description` and delegates on its own. **Explicit** — you (or a rule) name the
exact agent: `@agent-<name> …`, or a `/command` wired to it.

Every agent has a `/command` that runs it explicitly (in `.claude/skills/`), plus `@agent-<name>`.

| Agent | Fires (implicit) on… | Explicit command |
|-------|----------------------|------------------|
| `implementer` | build/add/change functionality | `/implement <change>` |
| `test-runner` | after code changes, or to add coverage | `/test [target]` |
| `code-reviewer` | just wrote/modified a chunk of code | `/review` |
| `security-auditor` | code touches auth / input / data access | `/audit [scope]` |
| `debugger` | a concrete error or test failure to trace | `/debug <symptom>` |
| `doc-writer` | docs missing or drifted | `/document <what>` |
| `researcher` | "how does X work?" / external context | `/research <question>` |

- **Route to depth.** Feature work runs the full **implement → test → review →
  audit → fix** chain; a single symptom or a read-only question uses one agent —
  don't pull the whole chain (over-delegation).
- **Enforce explicit runs** with a `context: fork` + `agent:` skill marked
  `disable-model-invocation: true` (see `.claude/skills/review/`), or an
  `agent`-type lifecycle hook for automatic runs. Memory guides; hooks enforce.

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
