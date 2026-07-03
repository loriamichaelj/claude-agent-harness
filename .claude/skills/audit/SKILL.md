---
name: audit
description: Run the security-auditor agent on code or the current diff. Deterministic explicit invocation — fires only when you type /audit, never on the model's judgment.
disable-model-invocation: true
context: fork
agent: security-auditor
---

# Security audit

<!-- Explicit-invocation command for the security-auditor agent. Same pattern as
     /review (see .claude/skills/review/SKILL.md). Usage: /audit [scope]. -->

Scan the following for exposed secrets, injection risks, broken auth/authz,
unsafe deserialization, path traversal, SSRF, and sensitive data in logs/errors:

$ARGUMENTS

If nothing is specified above, audit the current diff. For each finding give
severity, `file:line`, what's exploitable, and the remediation. Report; never edit.
