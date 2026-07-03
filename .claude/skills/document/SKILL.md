---
name: document
description: Run the doc-writer agent on code or docs. Deterministic explicit invocation — fires only when you type /document, never on the model's judgment.
disable-model-invocation: true
context: fork
agent: doc-writer
---

# Write or update documentation

<!-- Explicit-invocation command for the doc-writer agent. Same pattern as
     /review (see .claude/skills/review/SKILL.md). Usage: /document <what to document>. -->

Write or update documentation for the following — read the relevant code first
and document what it actually does, matching the project's existing doc style:

$ARGUMENTS

If nothing is specified above, find docs that have drifted from the code and
reconcile them. Flag anything you couldn't verify rather than guessing.
