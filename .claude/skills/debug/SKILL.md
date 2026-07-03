---
name: debug
description: Run the debugger agent on a known error or failure. Deterministic explicit invocation — fires only when you type /debug, never on the model's judgment.
disable-model-invocation: true
context: fork
agent: debugger
---

# Debug a failure

<!-- Explicit-invocation command for the debugger agent. Same pattern as
     /review (see .claude/skills/review/SKILL.md). Usage: /debug <error or symptom>. -->

Root-cause and apply the minimal fix for the following, then verify it:

$ARGUMENTS

If nothing is specified above, work from the most recent test failure or error.
Report: root cause, the evidence, the fix, how you verified it, and a prevention note.
