# Claude Agent Harness

A general-purpose scaffold for standing up an **agent-driven repository** on the Claude platform. Clone it, fill in the placeholders, and you start with the whole environment already wired: memory, a functional agent set, rules, skills, hooks, MCP wiring, and settings.

> **Guiding principle:** Engineer the *environment* — memory, agents, tool wiring — not the prompts that run inside it. Build the harness well and every task afterward gets cheaper. Push knowledge down the durability stack (into memory, rules, and skills) so it's inherited for free next time. Push *enforcement* into hooks, because memory guides but only hooks guarantee.

The full rationale — how orchestration and delegation work, the agent set, and every environment primitive — lives in **[`agent-harness.md`](docs/seed/agent-harness.md)**. This README is the quick start; the harness file is the reference.

---

## What you get

```
.
├── CLAUDE.md                 # root memory: architecture + conventions (<200 lines)
├── .mcp.json                 # project MCP servers (team-shared, secrets via ${VAR})
├── .gitignore                # ignores local/personal harness files
├── LICENSE                   # MIT (replace the placeholder holder/year)
├── docs/                     # human-authored source of truth
│   ├── SRS.md                #   requirements — WHAT to build (FR-*/NFR-*)
│   ├── SDD.md                #   design — HOW it's built (ADR-*)
│   ├── taste.md              #   quality contract — checkable rules (C*)
│   └── seed/                 #   reference material for reseeding new projects
│       ├── agent-harness.md          # THE reference — concepts, agent set, primitives
│       └── claude-markdown-notes.md  # coding-discipline field notes (referenced by CLAUDE.md)
├── src/                      # EXAMPLE module dir — rename/replace for your project
│   └── CLAUDE.md             #   nested memory; loads when agents touch this dir
└── .claude/                  # harness control plane
    ├── settings.json         #   permissions, hooks, env (team-shared)
    ├── settings.local.json.example  # copy → settings.local.json for personal overrides
    ├── rules/                #   modular instructions; paths: frontmatter scopes them
    │   ├── code-style.md
    │   └── api-design.md
    ├── agents/               #   functional subagents (the core five + two optional)
    ├── skills/               #   one directory per skill, SKILL.md entrypoint
    │   ├── implement/ test/ review/ audit/    # one /command per agent —
    │   ├── debug/ document/ research/         #   explicit, deterministic invocation
    │   └── example-skill/SKILL.md
    ├── hooks/                #   scripts referenced from settings hooks
    │   ├── lint-changed.sh
    │   └── on-worker-done.sh
    └── agent-memory/         #   per-agent persistent memory (project scope)
```

Every templated file marks what you need to fill in. Two conventions:

- **`<angle-bracket>` placeholders** — replace the text, keep the surrounding shape.
- **`<!-- HTML comment -->` maintainer notes** — instructions for you. These are stripped before Claude ever sees the file, so they cost nothing in context and can stay as long as you like.

---

## Quick start

```bash
# 1. Clone and re-point git at your own remote
git clone <this-repo-url> my-project && cd my-project
rm -rf .git && git init

# 2. Fill in the source of truth (what/why, then how)
$EDITOR docs/SRS.md docs/SDD.md docs/taste.md

# 3. Fill in root memory (keep it under 200 lines) and rename the example module dir
$EDITOR CLAUDE.md
mv src <your-first-module-dir>     # then edit its nested CLAUDE.md

# 4. Trim the agent set to what you need, wire skills onto agents that use them
ls .claude/agents/                 # core five + doc-writer + researcher

# 5. Make hooks executable
chmod +x .claude/hooks/*.sh

# 6. Add MCP servers you actually need (secrets via ${VAR}, never literals)
$EDITOR .mcp.json

# 7. Personal overrides (gitignored)
cp .claude/settings.local.json.example .claude/settings.local.json

# 8. Sanity-check inside Claude Code
claude
# then: /doctor  /context  /memory  /hooks  /mcp

# 9. Commit your seed
git add -A && git commit -m "Seed harness for <project>"
```

The fastest path to a first `CLAUDE.md` is to let `/init` draft one, then edit it toward the template here.

---

## The five-minute mental model

- **One orchestrator → many specialized workers.** The main session delegates bounded tasks to subagents that run in their own context and return a summary.
- **Invocation is implicit or explicit.** Implicit: the orchestrator matches an agent's `description` and delegates on its own. Explicit: you name it — `@agent-code-reviewer …` or a wired command like `/review`. Match delegation depth to the task — feature work runs the full implement → test → review → audit → fix chain; a single symptom uses one agent. See [Agent invocation and delegation](docs/seed/agent-harness.md#agent-invocation-and-delegation).
- **Specialize agents by *function*, not by architecture layer.** One `implementer` works across frontend/backend; layer knowledge lives in nested `CLAUDE.md` and path-scoped rules.
- **Where knowledge goes, by durability:** durable project facts → `CLAUDE.md`; scoped conventions → rules; reusable expertise → skill; the kind-of-thinking a task needs → agent; deterministic enforcement → hook; external data/actions → MCP.
- **Memory guides; hooks enforce.** Anything phrased "always"/"never" belongs in a hook or a permission `deny` rule, not just prose in `CLAUDE.md`.

Read [`agent-harness.md`](docs/seed/agent-harness.md) for the full treatment, including the parallelism modes (subagent / fork / agent team / dynamic workflow) and the verified frontmatter reference.

---

## Maintenance

Claude Code's frontmatter fields, hook events, and MCP schema change between releases. The reference is version-stamped and points at the live docs; re-verify the [reference index](docs/seed/agent-harness.md#reference-index) before reseeding a new project months from now.

## License

MIT — see [`LICENSE`](LICENSE). Replace the copyright holder and year with your own before publishing.
