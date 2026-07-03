<!--
  RULE — no `paths:` frontmatter, so this loads at launch like project memory.
  Use this for conventions that apply repo-wide but are too detailed for the
  root CLAUDE.md. Replace the placeholders; delete what doesn't apply.
-->

# Code style

- Formatting: `<formatter + how it's run, e.g. run `<fmt cmd>` — do not hand-format>`.
- Naming: <casing and naming conventions>.
- Imports: prefer what the project already depends on — check imports before
  reaching for a new library (see docs/seed/claude-markdown-notes.md §I, §VIII).
- Comments: explain *why*, not *what*; match the surrounding density.
- Diffs stay surgical: no reformatting unrelated lines (taste.md [C8]).
