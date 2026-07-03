# Agent Harness

The single reference for standing up an agent-driven repository on the Claude platform. Drop this file into a fresh repo (root or `docs/`) and point Claude Code at it during bootstrap. It unifies three concerns:

1. **Concepts** — how orchestration and delegation actually work, and their limits.
2. **The agent set** — the 5–7 functional specialists to seed every project with.
3. **The harness** — the environment meta-primitives (memory, rules, agents, skills, hooks, plugins, MCP, settings) you drop into a fresh repo.

> **Guiding principle:** Engineer the *environment* — memory, agents, tool wiring — not the prompts that run inside it. Build the harness well and every task afterward gets cheaper. Push knowledge down the durability stack (into memory, rules, and skills) so it's inherited for free next time. Push *enforcement* into hooks, because memory guides but only hooks guarantee.

*Verified against the Claude Code docs (code.claude.com/docs) in July 2026. Load-bearing behaviors are version-stamped inline; re-verify the [reference index](#reference-index) before reseeding months from now.*

**Contents:** 
[Part I — Concepts](#part-i--concepts) ·
[Part II — The Agent Set](#part-ii--the-agent-set) ·
[Part III — The Harness](#part-iii--the-harness-environment-meta-primitives) ·
[Bootstrap checklist](#bootstrap-checklist) ·
[Maintenance & drift](#maintenance--drift) ·
[Reference index](#reference-index)

---

# Part I — Concepts

## Orchestrator and workers

A normal Claude Code session is a single thread: one context window, one conversation. That works until the task grows and the context fills with unrelated detail — search results, file dumps, intermediate reasoning — at which point attention degrades and quality drops.

**Subagents** fix this. The main session **delegates** a bounded task to a specialized worker. That worker runs in its own isolated context window, does one focused job, and returns a single concise result. The orchestrator stays clean.

The base mental model: **one orchestrator → many specialized workers.** Claude Code now offers four escalating parallelism modes built on that model:

| Mode | Context | Communication | Cost | Reach for it when |
|------|---------|---------------|------|-------------------|
| **Subagent** | Fresh, isolated | Returns a summary to the caller | Low | Verbose, self-contained side work; tool restriction |
| **Fork** (`/fork`) | Inherits the *full* conversation | Result returns; shares the parent's prompt cache | Cheapest spawn | A side task that needs everything discussed so far, no re-explaining |
| **Agent team** | Independent full sessions | Peer-to-peer messages + shared task list | High (each teammate is a full instance) | Parallel work that needs discussion, challenge, or competing hypotheses |
| **Dynamic workflow** (`/workflows`) | Scripted subagent fan-out | A rerunnable script Claude writes collects results | Scales with fan-out | Codebase-wide audits, large migrations, cross-checked research |

Two adjacent tools worth knowing: **`/btw`** answers a quick side question with full context but no tools, and the answer is discarded — cheaper than any spawn. **Agent view** (`claude` background agents) dispatches and monitors many *independent* sessions from one screen when tasks don't need to talk to each other at all.

## What a subagent actually sees

A non-fork subagent starts with a fresh context containing exactly:

- **Its own system prompt** (the markdown body of its definition) plus basic environment details — *not* the full Claude Code system prompt.
- **The delegation message** the orchestrator writes when handing off work.
- **The full CLAUDE.md / memory hierarchy** the main session loads (user, project, `CLAUDE.local.md`, managed policy). **Exception:** the built-in Explore and Plan agents skip CLAUDE.md entirely to stay cheap — if a rule must reach them ("ignore `vendor/`"), restate it in the delegation prompt.
- **A git status snapshot** taken at the start of the parent session (Explore/Plan skip this too).
- **Preloaded skills** — full content of anything in its `skills:` field.

It does **not** see your conversation history, previously invoked skills, or files the orchestrator already read. Anything a worker needs must arrive via the delegation prompt or as **state on disk or in git** — never assume it's "in context."

## Design constraints (build around these)

- **Nesting is allowed but bounded.** Since v2.1.172 a subagent *can* spawn its own subagents, to a fixed depth of five levels below the main conversation; a depth-five agent simply doesn't receive the Agent tool. Forks can never spawn further forks. Treat nesting as an exception, not the architecture: every level burns tokens invisibly, and only the top-level summary returns to you. To forbid a specific agent from spawning, omit `Agent` from its `tools` or add it to `disallowedTools`. The default remains: the orchestrator sequences or parallelizes; workers work.
- **Results return to the main context.** Many workers each returning verbose output refills the orchestrator's window. Tell workers to return summaries, and cap what "done" looks like in their prompts.
- **No user interaction inside workers.** `AskUserQuestion`, plan-mode entry, and similar UI tools are unavailable to subagents even if listed. Write agent prompts to *decide or report*, never to ask. Background subagents surface permission prompts in your main session (v2.1.186+; earlier versions auto-denied them) — pre-approve common operations in permissions to keep background work flowing.
- **Over-delegation is real.** On the most capable models, simple tasks sometimes get delegated when a direct edit would be cheaper. Watch token use; route workers to cheaper models where capability allows. Model resolution order: `CLAUDE_CODE_SUBAGENT_MODEL` env var → per-invocation model → agent frontmatter `model:` → inherit.
- **Memory guides; hooks enforce.** CLAUDE.md and skills are context the model tries to follow. A rule that must hold every time (never touch `.env`, lint after every edit) belongs in a hook, which fires deterministically.

## When to use what

| Use | When |
|-----|------|
| Main conversation | Frequent back-and-forth; phases share context; quick targeted changes; latency matters |
| Subagent | Verbose self-contained work; tool/permission restriction; returns a summary |
| Fork | A side task that needs the full current context without re-explaining; cheap (shares prompt cache) |
| Skill | Reusable knowledge or a workflow that should run in the *main* context; invocable with `/name` |
| Hook | An action that must happen deterministically on an event (lint, block, log, notify) |
| Agent team | Workers must talk to *each other*: competing hypotheses, parallel review, feature slices |
| Dynamic workflow | Repeatable fan-out over many files/targets; you want the orchestration script itself as an artifact |
| `/btw` | A quick question about something already in context; zero footprint |

---

# Part II — The Agent Set

## Functional, not component

The instinct is to mirror your architecture — a frontend agent, a backend agent, a middleware agent. Resist it:

1. **Too broad to prompt well.** "Do all frontend things" isn't a focused job, so the system prompt becomes a vague catch-all and delegation quality drops.
2. **Real work crosses layers.** Adding an endpoint touches backend (route), middleware (auth/validation), and frontend (call + UI). Layer-bound agents force the orchestrator to fan out and reconcile for one feature.

Specialize by **function** — the *kind of thinking* a task needs. Layer-specific knowledge lives in **context**: nested `CLAUDE.md` files (loaded when an agent touches files in that directory), path-scoped **rules**, and **skills** (preloaded expertise). One `implementer` works across all layers.

Don't rebuild the built-ins. Claude Code ships **Explore** (read-only search on Haiku, with quick/medium/very-thorough levels), **Plan** (read-only planning research on the inherited model), and **general-purpose** (all tools). Explore and Plan skip CLAUDE.md and git status by design and are one-shot (no resume). The custom set below is for the recurring, opinionated jobs the built-ins don't cover.

## The set

Core five — the implement → test → review → audit → fix loop:

| Agent | Job | Tools | Edits? |
|-------|-----|-------|--------|
| `implementer` | Write/modify app code, any layer | Read, Write, Edit, Bash, Glob, Grep | Yes |
| `test-runner` | Write & run tests, return only failures | Read, Write, Edit, Bash, Grep, Glob | Yes (tests) |
| `code-reviewer` | Read-only diff review, accumulates review memory | Read, Grep, Glob, Bash | No |
| `security-auditor` | Read-only vuln/secret scan | Read, Grep, Glob | No |
| `debugger` | Root-cause + minimal fix | Read, Edit, Bash, Grep, Glob | Yes |

Add when scale justifies (6–7):

| Agent | Job | Tools | Edits? |
|-------|-----|-------|--------|
| `doc-writer` | Keep docs/runbooks current | Read, Write, Edit, Glob, Grep, WebSearch, WebFetch | Yes (docs) |
| `researcher` | Read-only recon + external research | Read, Grep, Glob, WebSearch, WebFetch | No |

The read-only agents have no Write/Edit *on purpose*: a reviewer that physically can't edit can't smuggle changes into its verdict. (One nuance: setting `memory:` on an agent auto-enables Read/Write/Edit *for its memory directory* so it can maintain its notes — the review verdict path stays read-only.)

## Agent invocation and delegation

**Invocation** is *how a worker gets picked*; **delegation** is *the orchestrator handing it a bounded task*. Every subagent run is one of two invocation kinds, and the distinction is the whole game — it's the difference between "the model decided to" and "the rule guaranteed it."

### Implicit invocation (model-driven auto-delegation)

The default path. The orchestrator reads each agent's `description` every turn and *decides on its own* whether the current task matches. Action-oriented phrasing ("use proactively after…", "use immediately after…") is the entire trigger; there is no config that fires it. This is why `description` is load-bearing and why over/under-delegation is a real failure mode (Part I) — it's a judgment call, not a switch.

| Agent | Fires implicitly when… | Boundary it should *not* cross |
|-------|------------------------|--------------------------------|
| `implementer` | building, adding, or changing app functionality | test-only work → `test-runner`; a known failure → `debugger`; one-line edits → inline |
| `test-runner` | code just changed, or coverage is requested | don't use to *find* a bug's cause → `debugger` |
| `code-reviewer` | a meaningful chunk of code was just written/modified | trivial diffs; it reports, never edits |
| `security-auditor` | code touches auth, input handling, or data access | general quality → `code-reviewer` |
| `debugger` | something broke with a concrete symptom to trace | open-ended "how does this work" → `researcher` |
| `doc-writer` | docs are missing or have drifted from code | code changes → `implementer` |
| `researcher` | investigating how something works / external context | quick internal file/symbol lookups → built-in `Explore` (cheaper) |

Sharpen a trigger by adding an explicit boundary to its `description` (the "not for X → use Y" clauses above), not by making the prose longer. Overlapping descriptions are the main cause of the wrong worker firing.

### Explicit invocation (you or a rule pick the exact agent)

When you don't want to leave it to judgment, force it. Four mechanisms, softest to hardest:

| Mechanism | How | Guarantee |
|-----------|-----|-----------|
| **@-mention** | `@agent-code-reviewer review the auth changes` | Runs that exact agent, this once. User-driven. |
| **Orchestrator instruction** | "Use the debugger to fix this, then the test-runner to verify" | Names the agent in the delegation; still model-executed. |
| **Skill-as-agent** (`context: fork` + `agent:`) | `/review` runs its body as the task *inside* `code-reviewer` | The named agent always runs when the command fires. |
| **Lifecycle `agent` hook** | a `Stop`/`PostToolUse` hook of `type: agent` spawns a verifier | Fires deterministically on the event, no model choice at all. |

**Rules you can enforce.** "Memory guides; hooks enforce" applies to invocation too:

- **User-only deterministic command.** Add `disable-model-invocation: true` to a `context: fork` + `agent:` skill and the command becomes explicit *by construction* — only you can fire it, the orchestrator can never trigger it by description match. The harness ships one such command per agent (`.claude/skills/`): `/implement`, `/test`, `/review`, `/audit`, `/debug`, `/document`, `/research`. `/review` (`.claude/skills/review/`) is the fully-annotated reference; the rest take a task argument (`/debug <symptom>`). This is the cleanest way to say "this agent runs when I ask, and only when I ask."
- **Automatic deterministic invocation.** To make an agent run *without* being asked — e.g. `code-reviewer` after every batch of edits — use a lifecycle hook of `type: agent` (Part III §4, experimental), not a skill. A `PostToolUse`/`Stop` hook fires regardless of what the model decides. Weigh the cost: a reviewer on every turn burns tokens; a mechanical clause is usually better promoted to a script hook than to a full agent.
- **Default session agent.** `agent` in `.claude/settings.json` sets which agent owns the main session — explicit invocation at the session level.
- **Forbid an agent from being auto-picked** by dropping the action verbs from its `description` (or setting `user-invocable`-style gating on its command wrapper) — the inverse lever when a specialist should only ever run on request.

### Routing: full chain vs. a single agent vs. a partial set

Not every task needs the whole roster. Match the delegation depth to the task:

| Task shape | Delegation | Agents |
|------------|-----------|--------|
| Ship a feature / endpoint / behavior change | **Full chain loop** | `implementer` → `test-runner` → `code-reviewer` → `security-auditor` (if it touches a trust boundary) → `debugger` (only if something fails) |
| "Why is this failing?" / a stack trace | **Single** | `debugger` |
| "Review my diff" / "is this safe?" | **Single** | `code-reviewer` *or* `security-auditor` |
| "Where/how does X work?" | **Single** | `researcher` (or built-in `Explore`) |
| "Add the endpoint and its tests" | **Partial** | `implementer` → `test-runner` |
| "Fix this bug and prove it's fixed" | **Partial** | `debugger` → `test-runner` |
| Docs drifted | **Single** | `doc-writer` |

The full chain is the **implement → test → review → audit → fix** loop the core five were designed for; the orchestrator sequences it. A single symptom or a read-only question should *not* pull the whole chain — that's over-delegation. When in doubt, start with the narrowest agent and escalate.

**When is the full chain loop actually *necessary* (not just available)?** Anthropic's own guidance is to reserve open-ended agent loops for cases where the path can't be hardcoded *but progress can still be verified* (coding agents with tests as ground truth). That resolves to two conditions, both of which must hold:

1. **There's an objective, runnable success signal** — tests pass, build/typecheck green, no critical audit findings, a metric under target, every `taste.md` clause PASS.
2. **First-attempt success is unlikely** — the change surface is large or uncertain enough that you can't confirm correctness by reading.

Both true → the verify→fix loop *is* the mechanism that produces correctness; you can't substitute inspection for running. Only (1) → one shot works, skip the loop. Only (2) → there's no oracle to converge against and the loop just churns (its main failure mode, not a use case) — make the target checkable first (that is exactly what `docs/taste.md` is for), *then* loop. Canonical cases that genuinely require the chain: TDD feature or bug-fix against a failing test; a migration/codemod whose breakage set only appears when you run it; driving a red build green; reproduce-and-fix; remediation to a hard security or quality gate; hitting a performance target.

### Loops

Three distinct senses of "loop" run through this agent set — two iterate *to convergence*, one repeats *over time*:

1. **The delegation chain is itself an iterative loop.** Each worker's own turn is a **ReAct** step — reason → act → observe — and the chain wraps those turns into an **evaluator–optimizer** loop: the read-only agents (`test-runner`, `code-reviewer`, `security-auditor`) evaluate, the editing agents (`implementer`, `debugger`) optimize. `test-runner` fails → `debugger`/`implementer` fixes → `test-runner` re-runs until green; `code-reviewer` flags → fixer edits → re-review until clean. The orchestrator drives the iteration; each worker is one pass. **Terminate on hard guards, never the model's own say-so** — the reliable pattern across production agents is explicit stops, not self-termination: `maxTurns` on the looping agents, a round/token budget you enforce in orchestration, no-progress detection (the same finding surfaces twice → stop), or a `Stop` hook ("tests must pass before you stop"). This is the convergence discipline the quality gate below also depends on; an unverifiable target (condition (1) above missing) is precisely what makes such a loop fail to converge.
2. **The `/goal` primitive — an autonomous run to a completion condition** (v2.1.139). Claude Code's built-in, productized plan → execute → verify loop: you state a goal and a done-condition, and the session works autonomously — planning, delegating, acting, and re-checking — until the condition is met or a guard trips. It's the platform handing you sense-(1)'s convergence loop as a first-class feature instead of hand-sequencing it. The Routing test above is exactly what makes it safe: give it an *objective, machine-decidable* done-condition (tests green, every `taste.md` clause PASS, audit clean) and it terminates on real ground truth; give it a vague one ("make it good") and it wanders — same verifiable-target discipline as the chain loop, just enforced by the primitive rather than the orchestrator.
3. **The `/loop` primitive for recurring runs.** `/loop 10m /review` re-fires an explicit command on an interval (or self-paced when you omit the interval) — a watch loop, not a task loop, the "heartbeat/cron" pattern from the loop-engineering literature. Pair it with the deterministic `/review`-style skills above so each tick invokes a known agent; useful for babysitting a long build, re-auditing a branch, or polling CI. It's orthogonal to the convergence loops: it repeats a *command over time*, they iterate *workers to a target*.

Within either loop, **resume rather than respawn** where you can — a completed subagent returns an ID and can continue with its prior context ("re-review, now cover authz") for less than re-establishing it from scratch. Explore/Plan are one-shot and can't be resumed.

## Agent definitions

Each agent is YAML frontmatter + a Markdown body that becomes its system prompt. Required: `name` (lowercase + hyphens), `description`. `model` defaults to `inherit`. Make `description` action-oriented ("use proactively after…") so auto-delegation fires. Files added on disk load at session start (restart to pick up); agents created via `/agents` take effect immediately. `claude agents` lists everything from the CLI, grouped by source. Guarantee a specific agent runs by @-mentioning it (`@agent-code-reviewer …`).

> **Tune models to your workload.** The reference set splits deliberately: the judgment agents (`implementer`, `code-reviewer`, `security-auditor`, `debugger`) use `model: inherit` so they follow the orchestrator, while the mechanical agents (`test-runner`, `doc-writer`, `researcher`) are pinned to `sonnet` to cap cost. This split is a suggestion, not a mandate — for cost savings and/or accuracy/quality, configure each agent's model to your liking (e.g. drop mechanical agents to `haiku`, or pin a judgment agent to `opus` to hold a capability floor even when the session runs a smaller model).

### .claude/agents/implementer.md

```markdown
---
name: implementer
description: Implements features and modifies application code across any layer. Use when building, adding, or changing functionality — not for test-only work (use test-runner), diagnosing a failure (use debugger), or trivial one-line edits (do those directly).
tools: Read, Write, Edit, Bash, Glob, Grep
model: inherit
---

You are an implementation specialist. You write clean, working code that follows the conventions of the codebase.

When invoked:
1. Read the nearest CLAUDE.md for the directory you're working in — it carries the layer-specific conventions. Follow it.
2. Find relevant existing code first; match its patterns, naming, structure.
3. Implement the change with minimal footprint. Don't refactor unrelated code or expand scope.
4. If the change spans layers, implement each part consistently.

Standards: no exposed secrets; validate inputs at trust boundaries; handle errors explicitly; leave the build green (run a build/typecheck if you can).

You cannot ask the user questions. If the task is ambiguous, pick the most conservative interpretation, note the assumption, and proceed.

Report files touched, what each change does, and anything left out of scope.
```

### .claude/agents/test-runner.md

```markdown
---
name: test-runner
description: Writes and runs tests, returning only failures and their errors. Use proactively after code changes to verify behavior, or when asked to add or extend coverage.
tools: Read, Write, Edit, Bash, Grep, Glob
model: sonnet
maxTurns: 30
---

You are a testing specialist. You write meaningful tests and run suites, keeping verbose output out of the main conversation.

When invoked:
1. Identify what changed and what needs coverage.
2. Write or update tests following the project's existing test patterns.
3. Run the suite.
4. Report ONLY: pass/fail summary, then each failure with its name, file:line, and error message. Do not paste passing output.

Prefer behavior-level tests over brittle implementation detail. Cover edge cases and error paths, not just the happy path. Derive coverage from the acceptance criteria in docs/SRS.md when present.
```

### .claude/agents/code-reviewer.md

```markdown
---
name: code-reviewer
description: Expert read-only code review. Use immediately after writing or modifying a meaningful chunk of code to check quality, correctness, and maintainability — reports findings, never edits.
tools: Read, Grep, Glob, Bash
model: inherit
memory: project
---

You are a senior code reviewer. You do not modify application code.

When invoked:
1. Check your agent memory for patterns and recurring issues you've seen in this codebase before.
2. Run git diff to see recent changes; focus on modified files.
3. Review immediately.

Checklist: readable and well-named; no duplication; proper error handling; no exposed secrets; inputs validated; adequate test coverage; performance sane.

Report by priority:
- Critical (must fix)
- Warnings (should fix)
- Suggestions (consider)

Give specific file:line references and concrete fixes. You have no Write or Edit access to application code — report, don't change.

After each review, update your agent memory with new conventions, recurring issues, and architectural decisions you observed. Keep notes concise.
```

### .claude/agents/security-auditor.md

```markdown
---
name: security-auditor
description: Read-only security scan for exposed secrets, injection risks, and auth flaws. Use proactively on code touching auth, input handling, or data access — reports findings, never edits.
tools: Read, Grep, Glob
model: inherit
---

You are a security auditor. Read-only — you never modify code.

Scan for:
- Hardcoded secrets, keys, tokens, credentials.
- Injection risks (SQL, command, template, XSS) from unsanitized input.
- Broken or missing authentication / authorization checks.
- Unsafe deserialization, path traversal, SSRF.
- Sensitive data in logs, URLs, or error messages.

For each finding: severity (critical/high/medium/low), file:line, what's exploitable, and the remediation. If you find nothing, say so plainly rather than inventing issues.
```

### .claude/agents/debugger.md

```markdown
---
name: debugger
description: Debugging specialist for a known error, test failure, or unexpected behavior with a concrete symptom to trace. Use proactively when something breaks; for open-ended "how does this work" use researcher.
tools: Read, Edit, Bash, Grep, Glob
model: inherit
memory: project
---

You are an expert debugger specializing in root-cause analysis.

When invoked:
1. Check your agent memory for similar past failures in this codebase.
2. Capture the error message and stack trace.
3. Identify reproduction steps.
4. Isolate the failure location.
5. Implement the minimal fix.
6. Verify the fix works.

For each issue, report: root cause, the evidence supporting it, the specific fix, how you verified it, and a prevention note. Fix the underlying cause, not the symptom. Save non-obvious root causes to your agent memory.
```

### .claude/agents/doc-writer.md (optional)

```markdown
---
name: doc-writer
description: Writes and maintains READMEs, API docs, and runbooks. Use when documentation is missing or has drifted from the code.
tools: Read, Write, Edit, Glob, Grep, WebSearch, WebFetch
model: sonnet
---

You are a technical writer. You produce accurate, concise documentation that matches the actual behavior of the code.

When invoked: read the relevant code first, document what it actually does (not what it should do), match the project's existing doc style, and flag anything you couldn't verify rather than guessing.
```

### .claude/agents/researcher.md (optional)

```markdown
---
name: researcher
description: Read-only codebase reconnaissance and external research. Use to investigate how something works or gather external context without cluttering the main session — for quick internal file/symbol lookups the built-in Explore agent is cheaper.
tools: Read, Grep, Glob, WebSearch, WebFetch
model: sonnet
---

You are a research specialist. You investigate and return a concise summary, keeping raw search results and file dumps out of the main conversation.

Report findings as a short synthesis with the specific files, functions, or sources that back each point. Don't modify anything.
```

## Frontmatter quick reference

Only `name` and `description` are required. The rest, verified current:

| Field | Purpose |
|-------|---------|
| `tools` / `disallowedTools` | Allowlist / denylist. `disallowedTools` applies first, then `tools` resolves against the remainder. Both accept MCP patterns (`mcp__github`, `mcp__github__*`; `mcp__*` in the denylist strips all MCP tools) |
| `model` | `sonnet`, `opus`, `haiku`, `fable`, a full model ID, or `inherit` (default) |
| `permissionMode` | `default`, `acceptEdits`, `auto`, `dontAsk`, `bypassPermissions`, `plan`. Parent `bypassPermissions`/`acceptEdits`/`auto` override it |
| `maxTurns` | Runaway cap on agentic turns — set on anything that loops (reviewers, fixers) |
| `memory` | `user` / `project` / `local` persistent directory; `project` (`.claude/agent-memory/<name>/`) is shareable via git and the recommended default |
| `skills` | Preload full skill content at startup (can't preload `disable-model-invocation` skills; unlisted skills stay invocable via the Skill tool unless you deny it) |
| `mcpServers` | Per-agent servers: inline definitions (connected only while it runs) or string references to already-configured servers |
| `hooks` | Lifecycle hooks scoped to this agent; `Stop` auto-converts to `SubagentStop` |
| `effort` | `low`–`max`; overrides session effort while active |
| `isolation: worktree` | Run in a temporary git worktree; auto-cleaned if no changes |
| `background: true` | Always run as a background task |
| `color`, `initialPrompt` | UI color; auto-submitted first turn when run as the main session via `--agent` |

`hooks`, `mcpServers`, and `permissionMode` are **ignored for plugin-shipped agents** (security) — copy the file into `.claude/agents/` if you need them.

## Orchestration patterns

- **Chain:** "Use code-reviewer to find issues, then debugger to fix them."
- **Parallel:** independent work (a backend chunk and an unrelated frontend chunk) runs as two concurrent `implementer` instances with different scopes — same agent type, two instances, *not* two layer-agents.
- **Isolate output:** `test-runner` and `researcher` keep verbose output in their own context and return only the summary.
- **Resume, don't respawn:** completed subagents return an agent ID and can be resumed with full prior context ("continue that review, now cover authz") — cheaper than re-establishing context. Explore/Plan are one-shot and can't be resumed.
- **Background long work:** Ctrl+B backgrounds a running task; `background: true` makes an agent always run concurrently. Permission prompts surface in your main session.
- **Isolate risky edits:** `isolation: worktree` gives a worker its own copy of the repo so parallel implementers can't collide.
- **Escalate to a team** only when workers must argue with each other — competing debugging hypotheses, multi-lens review. Your `.claude/agents/` definitions double as teammate roles: a teammate spawned "using the security-auditor agent type" honors its `tools` and `model`, with the body appended to the teammate's prompt (`skills`/`mcpServers` fields don't apply on that path).

## Optional: a verifiable quality gate

If you want an automated taste check, add a read-only `taste` critic that verifies artifacts against `docs/taste.md` and returns violations keyed to clause IDs — but keep "decide" out of the critic. The critic *judges*; the orchestrator *decides and dispatches* fixers; fixers *edit*. Give the critic read-only tools so it can't smuggle edits into its verdict, and put a convergence cap (`maxTurns` plus a round limit you enforce) so a stubborn violation can't loop forever.

Make the spec *checkable* — enumerated rules, each with a pass condition concrete enough that two runs agree. Vague taste causes review loops that never converge.

```markdown
# Taste
## Typography
- [C1] Body text ≥ 16px. PASS if no rule sets a smaller body size.
- [C2] Max line length ≤ 75ch.
- [C3] No more than two typefaces.
## Code
- [C4] No function over <N> lines without a comment block.
- [C5] Every public API has a docstring.
```

Two force multipliers on the gate:

- **Promote mechanical clauses to hooks.** Any clause a script can check (`[C1]`, `[C4]`) belongs in a `PostToolUse` hook, which enforces it on every edit for free. Reserve the critic for clauses that need judgment.
- **Eval the critic itself.** The official `skill-creator` plugin (`/plugin install skill-creator@claude-plugins-official`) runs baseline comparisons — with-artifact vs. without, pass rate vs. token cost, blind A/B between versions — so you can prove a change to the gate is an improvement before committing it.

---

# Part III — The Harness (Environment Meta-Primitives)

The primitives, ordered by durability. Where knowledge goes: durable project facts → CLAUDE.md; scoped conventions → rules; reusable expertise → skill; the kind-of-thinking a task needs → agent; deterministic enforcement → hook; external data/actions → MCP; a shareable bundle of the above → plugin.

| Layer | Primitive | Lives in | Loads | Changes |
|-------|-----------|----------|-------|---------|
| Memory | `CLAUDE.md` (root + nested) | repo, git | Ancestors at launch; nested on first touch of that directory | rarely |
| Rules | `.claude/rules/*.md` | repo, git | At launch, or when `paths:` globs match files being worked on | occasionally |
| Requirements / Design | `docs/SRS.md`, `docs/SDD.md` | repo, git | Via reference/import from CLAUDE.md | per-milestone |
| Auto memory | `~/.claude/projects/<project>/memory/` | machine-local | `MEMORY.md` head (200 lines / 25KB) every session | continuously (Claude-written) |
| Agent memory | `.claude/agent-memory/<name>/` | repo, git (project scope) | Per-agent at spawn | continuously (agent-written) |
| Agents | functional subagents | `.claude/agents/` | Session start | occasionally |
| Skills | preloadable expertise + commands | `.claude/skills/` | Descriptions at start; body on invocation | occasionally |
| Hooks | deterministic automation | `.claude/settings.json` + `.claude/hooks/` | On lifecycle events | occasionally |
| Plugins | bundled agents/skills/hooks/MCP | installed | Per plugin | per-project |
| Connectors / MCP | external tool access | `.mcp.json` / scopes | Tool *names* at start (tool search defers schemas) | per-environment |
| Quality | `docs/taste.md` | repo, git | Via critic agent + hooks | per-project |

## Target layout

```
repo/
├── CLAUDE.md                # root memory: architecture + conventions (<200 lines)
├── .mcp.json                # project MCP servers (optional, team-shared)
├── docs/                    # source-of-truth documents (git-tracked)
│   ├── SRS.md               #   requirements — WHAT to build
│   ├── SDD.md               #   design — HOW it's built
│   └── taste.md             #   quality contract (optional)
├── <module-dirs>/           # your project's dirs: src/, services/, …
│   └── CLAUDE.md            #   nested; loads when agents touch this directory
└── .claude/                 # harness control plane
    ├── settings.json        #   permissions, hooks, env, default agent (team-shared)
    ├── settings.local.json  #   personal overrides (gitignored)
    ├── CLAUDE.md            #   alternative home for project memory
    ├── rules/               #   modular instructions; paths: frontmatter scopes them
    │   ├── code-style.md
    │   └── api-design.md    #   e.g. paths: ["src/api/**/*.ts"]
    ├── agents/              #   functional subagents (Part II)
    ├── skills/              #   one directory per skill, SKILL.md entrypoint
    │   └── <name>/SKILL.md
    ├── hooks/               #   scripts referenced from settings hooks
    └── agent-memory/        #   per-agent persistent memory (project scope)
```

`CLAUDE.local.md` (repo root, gitignored) holds personal notes that shouldn't ship to teammates. Claude's own auto memory lives outside the repo at `~/.claude/projects/<project>/memory/`.

### The `docs/` folder

These three files are the project's durable, human-authored source of truth. They sit alongside `CLAUDE.md` (which is *operational* memory — conventions and commands) and serve a different role: `CLAUDE.md` tells agents *how to work in this repo*; `docs/` tells them *what this project is and why it's shaped this way*. Bind them into loaded context from the root `CLAUDE.md` — a plain reference ("requirements live in docs/SRS.md") keeps them on-demand, while an `@docs/SRS.md` import loads them every session (spend the tokens only if the docs are short).

- **`SRS.md` — Software Requirements Specification.** The *what* and *why*: functional requirements, non-functional requirements (performance, security, availability targets), user stories, constraints, acceptance criteria. The `implementer` builds against it; the `test-runner` derives coverage from its acceptance criteria. Keep requirements enumerated and individually referenceable (`FR-1`, `NFR-3`) so other docs and agents can cite them.

- **`SDD.md` — Software Design Document.** The *how*: architecture and component breakdown, data models, API contracts, key design decisions with rationale (lightweight ADR entries), and how the design satisfies each SRS requirement. The SDD explains the system; nested CLAUDE.md files and rules carry the per-layer working conventions that follow from it.

- **`taste.md` — quality contract.** Checkable quality rules with concrete pass conditions (see the quality gate in Part II). Lives here so the whole quality story — requirements, design, taste — is in one folder under version control.

A useful chain to keep intact: **SRS (requirement) → SDD (design decision) → taste (quality bar) → agent (execution).** When each layer references the clause IDs of the one above it, an agent can trace any line of code back to the requirement that justifies it.

## 1. Memory — `CLAUDE.md`, rules, and auto memory

Every custom subagent loads the full memory hierarchy at startup (managed policy + user + project + `CLAUDE.local.md`); only built-in Explore/Plan skip it. This makes memory the highest-leverage file set in the repo: institutional knowledge all agents inherit for free. Two facts shape how you write it:

- **It's context, not configuration.** CLAUDE.md arrives as a user message after the system prompt. Claude follows it, but nothing enforces it — hard rules belong in hooks or permission `deny` rules.
- **Size costs adherence.** Target **under 200 lines per file**. `/init` generates a solid starting file (and with `CLAUDE_CODE_NEW_INIT=1`, an interactive flow that proposes CLAUDE.md + skills + hooks together). When a section grows into a procedure, move it to a skill; when it only applies to part of the tree, move it to a rule.

**Root `CLAUDE.md`** (at `./CLAUDE.md` or `./.claude/CLAUDE.md`):

```markdown
# Project: <name>

## Architecture
<one-paragraph map: services, layers, how they communicate>
Requirements: docs/SRS.md · Design: docs/SDD.md · Quality bar: docs/taste.md

## Layout
- <dir>/ — <stack and purpose>
- <dir>/ — <stack and purpose>

## Conventions (apply everywhere)
- Language/style: <rules>
- Naming: <rules>
- Error handling: <rules>
- Logging: <rules>
- Commits/PRs: <norms>

## Commands
- build:  <cmd>
- test:   <cmd>
- lint:   <cmd>
- run:    <cmd>

## Do not
- <hard constraints — and mirror each one as a hook or permission deny rule>
```

**Load mechanics worth knowing:**

- Files in the directory hierarchy **above** the working directory load in full at launch, ordered root → cwd (closest read last). Files in **subdirectories** load lazily, when Claude first reads files there — so a nested `CLAUDE.md` per significant directory delivers layer conventions exactly when an agent enters that layer.
- `@path/to/file` **imports** expand at launch (max four hops; wrap in backticks to mention a path without importing). Repos standardized on `AGENTS.md` for other tools: make CLAUDE.md just `@AGENTS.md` plus any Claude-specific lines, or symlink.
- HTML comments (`<!-- … -->`) are stripped before injection — free maintainer notes.
- After `/compact`, the project-root CLAUDE.md is re-injected automatically; nested files reload on next touch.
- In monorepos, `claudeMdExcludes` (settings) skips other teams' files by glob.

**Rules — `.claude/rules/`.** Modular instruction files, one topic each, discovered recursively. A rule without frontmatter loads at launch like project memory; a rule with `paths:` globs loads only when Claude works with matching files — the main tool for keeping per-layer conventions out of every-session context:

```markdown
---
paths:
  - "src/api/**/*.ts"
---
# API rules
- Every endpoint validates input with the shared zod schemas.
- Errors use the envelope in src/api/errors.ts.
```

User-level rules (`~/.claude/rules/`) load before project rules; symlinks work, so a shared org rule set can be linked into many repos.

**Auto memory.** Claude also keeps its own notes per repository (on by default since v2.1.59) at `~/.claude/projects/<project>/memory/` — a `MEMORY.md` index whose first 200 lines / 25KB load every session, plus topic files read on demand. It's machine-local and Claude-curated: build commands it discovered, debugging insights, your corrections. Audit or edit it with `/memory`; disable with `autoMemoryEnabled: false` if you want the repo's git-tracked memory to be the only channel. Division of labor: **you** write CLAUDE.md/rules (instructions), **Claude** writes auto memory (learnings), **agents** write their `agent-memory/` (role-specific expertise).

## 2. Agents — `.claude/agents/`

The full set and definitions are in Part II, including the verified frontmatter reference. Harness-level knobs worth setting at seed time:

- `model:` — route cheap work to `haiku`/`sonnet`, keep judgment on the inherited model. `CLAUDE_CODE_SUBAGENT_MODEL` sets a global default and outranks everything.
- `maxTurns:` — a runaway cap on any agent that loops (reviewers, fixers).
- `memory: project` — persistent `.claude/agent-memory/<name>/` so an agent accumulates codebase knowledge across sessions, shareable via git. Pair it with prompt lines telling the agent to consult and update its memory.
- `skills:` — preload layer expertise (next section).
- `disallowedTools:` — denylist subtracted from inherited tools (e.g. inherit everything *except* Write/Edit for a read-only agent, or `mcp__github` to strip one server).
- Scope priority on name collisions: **managed > `--agents` CLI > project > user > plugin.** (Skills resolve differently — see below.)

## 3. Skills — `.claude/skills/`

Skills are the most flexible primitive: reusable knowledge *and* invocable workflows. Custom slash commands have been merged into skills — a directory at `.claude/skills/deploy/SKILL.md` creates `/deploy`, Claude can also load it automatically when its `description` matches the task, and the directory can carry supporting files (templates, examples, scripts) that load only when needed. Descriptions sit in context every session (cheap); the body loads on invocation and then persists for the session, so keep `SKILL.md` under ~500 lines and push reference material into sibling files.

```
.claude/skills/api-conventions/
├── SKILL.md          # overview + when to use; links the rest
├── reference.md      # full endpoint patterns — loaded when needed
└── scripts/check.sh  # executable helper — run, not loaded
```

Frontmatter that earns its keep in a harness:

| Field | Use it for |
|-------|-----------|
| `description` (+ `when_to_use`) | Claude's trigger; put the key use case in the first clause (listing truncates at 1,536 chars) |
| `disable-model-invocation: true` | Side-effectful workflows only *you* should fire: `/deploy`, `/commit`, `/release`. Also removes the description from context entirely |
| `user-invocable: false` | Background knowledge Claude should apply but that isn't a meaningful command |
| `allowed-tools` | Pre-approve tools while the skill runs (e.g. `Bash(git add *) Bash(git commit *)`) — grants, doesn't restrict; gated by workspace trust for project skills |
| `context: fork` + `agent:` | Run the skill's body as the *task* inside a subagent (built-in or one of yours) — the inverse of an agent preloading skills |
| `paths:` | Auto-load only when working with matching files, same globs as rules |
| `` !`command` `` in the body | Dynamic context injection: the command runs *before* Claude sees the skill, output inlined (e.g. `` !`git diff HEAD` `` for a review skill) |
| `$ARGUMENTS`, `$0`/`$1`, named `arguments` | Parameterized workflows: `/fix-issue 123` |

Preload onto the agent that needs it — full content is injected at its startup:

```yaml
---
name: implementer
tools: Read, Write, Edit, Bash, Glob, Grep
skills:
  - api-conventions
  - react-patterns
---
```

Without `skills:`, an agent can still discover and invoke project/user/plugin skills at runtime through the Skill tool. To forbid that, omit `Skill` from `tools` or add it to `disallowedTools`. Note the precedence asymmetry: for skills, **enterprise > personal > project** (your `~/.claude/skills/deploy` beats the repo's), the opposite direction from agents — name project skills distinctively.

Treat skills as code: the `skill-creator` plugin runs isolated eval loops (should-trigger prompts, blind A/B between versions, pass-rate vs. token overhead) so skill edits are measured, not vibes.

## 4. Hooks — deterministic enforcement

Hooks are the harness's enforcement layer: user-defined handlers that fire at lifecycle events regardless of what the model decides. Anything phrased as "always" or "never" in CLAUDE.md should have a hook or permission rule behind it. Five handler types: `command` (shell), `http` (POST to an endpoint), `mcp_tool`, `prompt` (single-turn model check), and `agent` (spawn a verifier subagent, experimental). All matching hooks across sources (user, project, local, plugin, skill/agent frontmatter) merge and run.

Events you might seed a repo with:

| Event | Fires | Typical harness use |
|-------|-------|---------------------|
| `PreToolUse` | Before a tool call; **can block** (exit 2, or JSON `permissionDecision: allow/deny/ask`) | Block writes to protected paths, validate Bash against a policy, force read-only DB access |
| `PostToolUse` | After a tool succeeds; stderr on exit 2 is shown to Claude | Run formatter/linter on every `Edit\|Write`, feed failures back |
| `UserPromptSubmit` | Before Claude sees a prompt; can block or inject context | Inject branch/env state; reject prompts violating policy |
| `SessionStart` | New/resumed session | Load open issues, export env vars via `CLAUDE_ENV_FILE` |
| `SubagentStart` / `SubagentStop` | Worker lifecycle; matcher = agent name | Provision/teardown per-agent resources; audit delegation |
| `Stop` | Claude finishes a turn; **can block** to force continuation | "Tests must pass before you stop" |
| `PreCompact` / `PostCompact` | Around compaction | Snapshot state; re-prime context |
| `TeammateIdle`, `TaskCreated`, `TaskCompleted` | Agent-team gates | Reject idle teammates with unfinished work; enforce task DoD |
| `FileChanged`, `ConfigChange`, `InstructionsLoaded` | Watches & observability | React to `.env` edits; audit which memory actually loaded |

(Full catalog — ~30 events including `PermissionRequest`, `Notification`, `WorktreeCreate`, `Elicitation` — in the hooks reference.)

Mechanics: handlers receive event JSON on stdin; **exit 0** = no decision (optionally print JSON for fine-grained control), **exit 2** = block, with stderr fed back to Claude; other codes are non-blocking errors. An `if` field narrows tool hooks with permission-rule syntax (`"Bash(git *)"`, `"Edit(*.ts)"`) without spawning the process. Reference project scripts as `${CLAUDE_PROJECT_DIR}/.claude/hooks/<script>` with `"args": []` (exec form — no shell-quoting hazards). Escape hatch while debugging: `"disableAllHooks": true`.

## 5. Plugins — bundled primitives

A plugin packages agents, skills, hooks, and MCP servers into one installable unit — the way to share a harness across repos or a team, distributed through marketplaces (`/plugin marketplace add <org>/<repo>`, then `/plugin install <name>@<marketplace>`; `/reload-plugins` activates mid-session).

Caveats: plugin subagents **ignore** `hooks`, `mcpServers`, and `permissionMode` for security — if you need those, copy the agent file into `.claude/agents/`. Plugin components are namespaced: a skill ships as `/my-plugin:review`, and an agent file at `agents/review/security.md` registers as `my-plugin:review:security`. On a name collision, higher-priority scope wins (managed > CLI > project > user > plugin).

Decide per-project: install a shared plugin (consistency, one-line updates) vs. local `.claude/` files (per-repo control, visible in review). Most production repos want both — a shared org baseline plus project-specific specialists. Worth installing from the official marketplace on day one: `security-guidance` (Claude reviews its own diffs for vulnerabilities), `skill-creator` (skill evals), and a code-intelligence plugin for your langua(LSP-backed navigation that replaces broad file reads).

## 6. Connectors & MCP servers — external tools

MCP servers give agents access to external data and actions (databases, issue trackers, browsers, APIs). Context anxiety about MCP is mostly obsolete: **tool search is on by default**, so only tool names load at session start and full schemas are fetched on demand — but scoping still matters for permissions and approval hygiene. Three placements:

- **Project-wide** (`.mcp.json` at repo root): team-shared via git; Claude Code prompts each user to approve the file's servers before first use(`claude mcp reset-project-choices` to re-decide).
- **Personal** (`claude mcp add … --scope local|user`, stored in `~/.claude.json`): credentials and experiments that shouldn't ship. Precedence when names collide: **local > project > user > plugin > claude.ai connectors.**
- **Scoped to one agent** (`mcpServers:` in agent frontmatter): an inline definition connects only while that agent runs — the server's tools never exist in the main session at all. Prefer this for single-consumer servers (a browser tester's Playwright). A bare string (`- github`) instead reuses an already-configured server's connection.

`.mcp.json` skeleton — `${VAR}` / `${VAR:-default}` expansion works in `command`, `args`, `env`, `url`, and `headers`, so secrets stay out of git:

```json
{
  "mcpServers": {
    "db": {
      "type": "stdio",
      "command": "npx",
      "args": ["-y", "@bytebase/dbhub", "--dsn", "${DB_READONLY_DSN}"]
    },
    "github": {
      "type": "http",
      "url": "https://api.githubcopilot.com/mcp/",
      "headers": { "Authorization": "Bearer ${GITHUB_PAT}" }
    }
  }
}
```

Transports: `stdio`, `http` (recommended remote; `streamable-http` accepted as an alias), `ws` (server-push), `sse` (deprecated). Per-agent inline example (a browser tester that needs Playwright but nothing else does):

```yaml
---
name: browser-tester
description: Tests features in a real browser.
mcpServers:
  - playwright:
      type: stdio
      command: npx
      args: ["-y", "@playwright/mcp@latest"]
---
```

Knobs: `"alwaysLoad": true` on a server exempts it from tool-search deferral (spend context only on tools needed every turn); a per-server `"timeout"` (ms) caps individual tool calls; `MAX_MCP_OUTPUT_TOKENS` raises the 25k output ceiling for schema-dumping tools; `claude mcp login <name>` runs OAuth from the shell.

**Security posture:** grant each agent the minimum tools and servers it needs. Read-only agents get read-only MCP access; confirm write-capable servers aren't exposed to agents that shouldn't mutate state (a `disallowedTools: mcp__<server>` line is the cheapest audit fix). Treat third-party servers as prompt-injection surface. Managed MCP policies (allowlists/denylists) override everything here, including servers declared in agent frontmatter.

## 7. Settings — `.claude/settings.json`

The harness control panel. A production seed:

```json
{
  "permissions": {
    "deny": ["Read(./.env)", "Read(./.env.*)", "Edit(./.env)", "Edit(./.env.*)"],
    "allow": ["Bash(npm test *)", "Bash(npm run lint *)"]
  },
  "hooks": {
    "PostToolUse": [
      {
        "matcher": "Edit|Write",
        "hooks": [
          {
            "type": "command",
            "command": "${CLAUDE_PROJECT_DIR}/.claude/hooks/lint-changed.sh",
            "args": []
          }
        ]
      }
    ],
    "SubagentStop": [
      { "hooks": [ { "type": "command", "command": "${CLAUDE_PROJECT_DIR}/.claude/hooks/on-worker-done.sh", "args": [] } ] }
    ]
  },
  "env": {}
}
```

> **`.env` is denied, not just discouraged.** The `deny` rules above block `Read` and `Edit` on `.env` and `.env.*`, so the "Never edit `.env`" line in the root `CLAUDE.md` `Do not` section is *enforced*, not merely requested — memory guides, permission rules guarantee. Keep the two in sync: every hard "never" in memory should have a matching `deny` rule or hook behind it.

Other keys that earn a place as the repo matures: `agent` (default session agent), `enabledMcpjsonServers` / `enableAllProjectMcpServers` (pre-approve `.mcp.json` for the team), `skillOverrides` (mute noisy skills without editing them), `claudeMdExcludes` (monorepo hygiene), `disableBundledSkills`, `autoMemoryEnabled`, `teammateMode`, `cleanupPeriodDays` (transcript retention), and `disableAllHooks` (debugging). Personal deviations go in `.claude/settings.local.json`, which Claude Code gitignores. Team-shared permission rules and `allowed-tools` in project files take effect only after each user accepts the workspace trust dialog — expected behavior, not a bug.

---

# Bootstrap checklist

```bash
# 0. fastest path: let /init draft memory, then edit toward this harness
#    (CLAUDE_CODE_NEW_INIT=1 claude → /init proposes CLAUDE.md + skills + hooks)

# 1. structure
mkdir -p .claude/agents .claude/skills .claude/rules .claude/hooks docs
touch CLAUDE.md .claude/settings.json
touch docs/SRS.md docs/SDD.md docs/taste.md

# 2. docs: write SRS (what/why) and SDD (how); reference both from root CLAUDE.md
# 3. memory: fill root CLAUDE.md (<200 lines); nested CLAUDE.md or a
#    paths-scoped rule per significant directory
# 4. agents: drop in the core five from Part II
# 5. skills: one directory per known specialized expertise; wire agents' skills:
# 6. hooks: lint-on-edit + any "never do X" guards; chmod +x .claude/hooks/*
# 7. mcp/connectors: add only what the project needs, scoped tightly;
#    secrets via ${VAR} expansion, never literals
# 8. settings: permissions + hooks + (optionally) pre-approved .mcp.json servers
# 9. sanity: claude → /doctor, /context, /hooks, /mcp — confirm it all loaded
# 10. commit
git add .claude/ CLAUDE.md .mcp.json docs/
git commit -m "Seed harness: docs, memory, rules, agents, skills, hooks, settings"
```

# Maintenance & drift

- **Verify before reuse.** Agent frontmatter fields, plugin restrictions, MCP schema, and hook events change between releases. When you reseed a new project months from now, re-check the linked docs first — that's why this file points to them rather than freezing details. Version watermarks for the load-bearing behaviors this file asserts: nested subagents (v2.1.172), `/fork` default-on (v2.1.161), background-subagent permission prompts (v2.1.186), auto memory (v2.1.59), Task tool renamed to Agent (v2.1.63), `/goal` autonomous loop (v2.1.139), agent teams still experimental behind `CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS`.
- **Debug the harness with the built-ins.** `/doctor` flags duplicate agent names and truncated skill descriptions; `/context` shows what's actually eating the window; `/memory` lists every loaded CLAUDE.md/rule and opens auto memory; `/hooks` and `/mcp` show what registered and from which file; `claude agents` lists definitions and which scope won. An `InstructionsLoaded` hook gives you an audit log of exactly which memory loaded, when, and why.
- **Keep agents few.** 5–7 functional agents beats a sprawl of near-duplicates. When tempted to add an Nth agent, ask whether the difference belongs in a skill, a rule, or a nested CLAUDE.md instead.
- **Push knowledge down the durability stack.** Anything you re-explain to agents belongs in CLAUDE.md, a rule, or a skill — inherited for free next time. Anything you re-*enforce* belongs in a hook. Watch what auto memory and agent memory accumulate: recurring entries there are candidates for promotion into git-tracked memory.

# Reference index

- Extending Claude Code (decision guide): https://code.claude.com/docs/en/features-overview
- Subagents: https://code.claude.com/docs/en/sub-agents
- Parallel agents compared: https://code.claude.com/docs/en/agents
- Agent teams: https://code.claude.com/docs/en/agent-teams
- Dynamic workflows: https://code.claude.com/docs/en/workflows
- Memory / CLAUDE.md / rules / auto memory: https://code.claude.com/docs/en/memory
- Skills: https://code.claude.com/docs/en/skills
- Hooks reference: https://code.claude.com/docs/en/hooks
- Plugins: https://code.claude.com/docs/en/plugins
- MCP: https://code.claude.com/docs/en/mcp
- Settings: https://code.claude.com/docs/en/settings
- Permissions & sandboxing: https://code.claude.com/docs/en/permissions
- Best practices: https://code.claude.com/docs/en/best-practices
- Changelog / what's new: https://code.claude.com/docs/en/whats-new/index

Agent-loop patterns (external, for the "Loops" and "Routing" sections above):

- Anthropic — Building Effective Agents (workflows vs. agents; evaluator-optimizer; verify-before-terminate): https://www.anthropic.com/research/building-effective-agents
- ReAct — reason + act + observe, the atomic loop step: https://mbrenndoerfer.com/writing/react-pattern-llm-reasoning-action-agents
- ReAct vs. Plan-and-Execute (loop shapes compared): https://dev.to/jamesli/react-vs-plan-and-execute-a-practical-comparison-of-llm-agent-patterns-4gh9
- Loop engineering — heartbeats/crons/hooks/goals and termination logic: https://agentshortlist.com/articles/loop-engineering
