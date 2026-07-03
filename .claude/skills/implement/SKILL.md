---
name: implement
description: Run the implementer agent on a described change. Deterministic explicit invocation — fires only when you type /implement, never on the model's judgment.
disable-model-invocation: true
context: fork
agent: implementer
---

# Implement a change

<!-- Explicit-invocation command for the implementer agent. Same pattern as
     /review — see .claude/skills/review/SKILL.md for the fully-annotated
     reference, and docs/seed/agent-harness.md → "Agent invocation and
     delegation". Usage: /implement <what to build or change>. -->

Implement the following, following this project's conventions (`CLAUDE.md`,
`.claude/rules/`) with a minimal footprint — don't refactor unrelated code:

$ARGUMENTS

If nothing is specified above, work from the current diff and recent changes.
Report files touched, what each change does, and anything left out of scope.
