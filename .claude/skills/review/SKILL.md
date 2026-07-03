---
name: review
description: Run the code-reviewer agent on the current diff. Deterministic explicit invocation — fires only when you type /review, never on the model's judgment.
disable-model-invocation: true
context: fork
agent: code-reviewer
---

# Review the current diff

<!--
  This skill is the reference example of an ENFORCEABLE explicit-invocation rule
  (see docs/seed/agent-harness.md → "Agent invocation and delegation").

  How it works:
    context: fork + agent: code-reviewer  → runs THIS body as the task inside
                                            the code-reviewer subagent, so the
                                            reviewer is guaranteed to run.
    disable-model-invocation: true        → only YOU can fire it (via /review);
                                            the orchestrator can never trigger it
                                            by matching a description. This is
                                            what makes the invocation explicit
                                            rather than a judgment call.

  Clone this directory to wire deterministic commands for the other agents,
  e.g. /audit → security-auditor, /debug → debugger. Change `agent:` and the
  body; keep `context: fork` and `disable-model-invocation: true`.

  To make review run AUTOMATICALLY (not just on demand), don't use a skill —
  use an `agent`-type hook on a lifecycle event instead. That path is documented
  in the reference under "Rules you can enforce."
-->

Review the working-tree changes against this project's conventions
(`CLAUDE.md`, `.claude/rules/`) and quality bar (`docs/taste.md`).

Report by priority — Critical (must fix) / Warnings (should fix) /
Suggestions (consider) — with `file:line` references and concrete fixes.
Do not modify code; report only.
