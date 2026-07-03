---
name: test
description: Run the test-runner agent to write and run tests. Deterministic explicit invocation — fires only when you type /test, never on the model's judgment.
disable-model-invocation: true
context: fork
agent: test-runner
---

# Write and run tests

<!-- Explicit-invocation command for the test-runner agent. Same pattern as
     /review (see .claude/skills/review/SKILL.md). Usage: /test [target]. -->

Add or update tests for the following, then run the suite:

$ARGUMENTS

If nothing is specified above, cover the current diff. Report ONLY a pass/fail
summary, then each failure with its name, `file:line`, and error message.
