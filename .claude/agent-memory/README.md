# Agent memory

Per-agent persistent memory, project-scoped and shareable via git. An agent with `memory: project` in its frontmatter (here: `code-reviewer`, `debugger`) accumulates codebase knowledge across sessions in `.claude/agent-memory/<agent-name>/`.

- **Who writes it:** the agent itself, as it works — recurring issues, conventions it observed, non-obvious root causes.
- **Who writes the rest:** *you* write `CLAUDE.md` / rules (instructions); *Claude* writes its own auto-memory (`~/.claude/projects/<project>/memory/`, machine-local); agents write here (role-specific expertise).
- **Promotion:** when an entry here recurs across projects or matters to everyone, promote it up the durability stack into a git-tracked `CLAUDE.md`, a rule, or a skill.

Subdirectories are created on demand when an agent first records a note. This README just keeps the directory in git; delete it once real memory lands.
