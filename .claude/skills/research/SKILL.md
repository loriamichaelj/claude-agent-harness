---
name: research
description: Run the researcher agent to investigate a question. Deterministic explicit invocation — fires only when you type /research, never on the model's judgment.
disable-model-invocation: true
context: fork
agent: researcher
---

# Investigate and report

<!-- Explicit-invocation command for the researcher agent. Same pattern as
     /review (see .claude/skills/review/SKILL.md). Usage: /research <question>. -->

Investigate the following and return a concise synthesis, keeping raw search
results and file dumps out of the main conversation:

$ARGUMENTS

Back each point with the specific files, functions, or sources. Don't modify anything.
