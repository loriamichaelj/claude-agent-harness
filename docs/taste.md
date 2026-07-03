<!--
  QUALITY CONTRACT — checkable quality rules.
  Each clause needs a pass condition concrete enough that two runs agree; vague
  taste causes review loops that never converge. Two force multipliers:
    1. Promote any clause a script can check (line length, body size) to a
       PostToolUse hook — enforced on every edit for free.
    2. Reserve the read-only `taste` critic (optional agent) for clauses that
       need judgment; it JUDGES against clause IDs, the orchestrator DECIDES,
       fixers EDIT.
  Replace the examples with your project's real bar. Keep clause IDs stable so
  agents and the critic can cite them.
-->

# Taste — Quality Contract

## Typography <!-- for any UI the project ships; delete if headless -->
- **[C1]** Body text ≥ 16px. PASS if no rule sets a smaller body size.
- **[C2]** Max line length ≤ 75ch for prose.
- **[C3]** No more than two typefaces.

## Code
- **[C4]** No function over <N> lines without a comment block. <!-- hook-checkable -->
- **[C5]** Every public API has a docstring.
- **[C6]** No commented-out code committed to main.
- **[C7]** Inputs validated at trust boundaries (ties to NFR-2).

## Diffs
- **[C8]** Every changed line is justifiable by the task; no drive-by reformatting.
- **[C9]** New dependencies are declared with a reason (see seed/claude-markdown-notes.md §VIII).

<!-- Add project-specific clauses. Prefer objective pass conditions over
     adjectives ("clean", "readable") — those don't converge. -->
