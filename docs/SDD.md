<!--
  SOFTWARE DESIGN DOCUMENT — the HOW.
  Explains the system: architecture, data models, contracts, and the key
  decisions with rationale. Nested CLAUDE.md files and .claude/rules/ carry the
  per-layer working conventions that FOLLOW from this design; keep those there,
  not here. Show how the design satisfies each SRS requirement. Replace all
  <placeholders>.
-->

# <Project> — Software Design Document

## 1. Architecture overview

<Components and how they fit together. A diagram or ASCII sketch helps.
Reference the requirements each component satisfies: "the API layer satisfies
FR-1, FR-2".>

## 2. Component breakdown

- **<Component>** — <responsibility, tech, satisfies FR-*>
- **<Component>** — <responsibility, tech, satisfies FR-*>

## 3. Data models

<Key entities, their fields, and relationships. Note storage and lifecycle.>

## 4. API / interface contracts

<Endpoints, message formats, or public interfaces. Request/response shapes and
error envelopes.>

## 5. Design decisions (lightweight ADRs)

<!-- One entry per non-obvious choice. Keep them short but keep the rationale —
     it's the first thing a future maintainer (human or agent) will want. -->

### ADR-1: <decision title>
- **Context:** <what forced a choice>
- **Decision:** <what we chose>
- **Rationale:** <why, over the alternatives>
- **Consequences:** <trade-offs accepted>

### ADR-2: <decision title>
- **Context / Decision / Rationale / Consequences:** …

## 6. Requirements traceability

<!-- The chain that lets an agent trace code back to the requirement that
     justifies it: SRS (requirement) → SDD (design) → taste (quality bar). -->

| Requirement | Satisfied by |
|-------------|--------------|
| FR-1        | <component / ADR> |
| FR-2        | <component / ADR> |
| NFR-1       | <component / ADR> |
