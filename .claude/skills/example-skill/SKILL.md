---
name: example-skill
description: EXAMPLE skill — replace or delete. Demonstrates the SKILL.md shape. Put the key use case in this first clause; it's Claude's trigger and sits in context every session (listing truncates at 1,536 chars). Invocable as /example-skill.
# when_to_use: <second-order trigger detail, optional>
# disable-model-invocation: true   # for side-effectful commands only YOU fire (/deploy, /commit)
# user-invocable: false            # for background knowledge that isn't a real command
# allowed-tools: Bash(git add *) Bash(git commit *)   # pre-approve tools while this skill runs
# paths: ["src/**"]                # auto-load only when working with matching files
---

# <Skill name>

<!--
  This is the entrypoint. Descriptions load every session (cheap); this body
  loads on invocation and persists for the session — keep it under ~500 lines
  and push bulk into sibling files (reference.md) that load only when needed.
  Executable helpers (scripts/) are RUN, not loaded into context.
  Delete this whole directory if you don't need an example.
-->

## When to use this

<One or two lines describing exactly when this workflow applies.>

## Steps

1. <Step — reference ./reference.md for the full patterns.>
2. <Step — run `scripts/check.sh` to validate.>
3. <Step.>

## Supporting files

- `reference.md` — full patterns and examples (loaded on demand).
- `scripts/check.sh` — executable helper (run, not loaded).

<!-- Dynamic context injection: a line like  !`git diff HEAD`  in this body runs
     BEFORE Claude sees the skill and inlines its output. Parameterize with
     $ARGUMENTS, $0/$1, or a named `arguments:` field for commands like
     /fix-issue 123. -->
