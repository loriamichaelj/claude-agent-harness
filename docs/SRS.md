<!--
  SOFTWARE REQUIREMENTS SPECIFICATION — the WHAT and WHY.
  Human-authored source of truth. The implementer builds against this; the
  test-runner derives coverage from the acceptance criteria below.
  Keep every requirement individually referenceable (FR-1, NFR-3, US-2) so the
  SDD, taste.md, and agents can cite it. Replace all <placeholders>.
-->

# <Project> — Software Requirements Specification

## 1. Purpose & scope

<What is this system for? Who uses it? What is explicitly out of scope?>

## 2. Functional requirements

<!-- Enumerate. Each FR is a single testable capability. -->

- **FR-1** — <The system shall …>
- **FR-2** — <The system shall …>
- **FR-3** — <The system shall …>

## 3. Non-functional requirements

<!-- Performance, security, availability, accessibility targets — with numbers. -->

- **NFR-1 (Performance)** — <e.g. p95 request latency < 200ms at 100 rps>
- **NFR-2 (Security)** — <e.g. all inputs validated at trust boundaries; no secrets in logs>
- **NFR-3 (Availability)** — <e.g. 99.9% monthly uptime>

## 4. User stories

- **US-1** — As a <role>, I want <capability> so that <benefit>. (satisfies FR-1)
- **US-2** — As a <role>, I want <capability> so that <benefit>.

## 5. Constraints

- <Tech, regulatory, budget, or timeline constraints that bound the design>

## 6. Acceptance criteria

<!-- The test-runner turns these into tests. Make each one observable:
     given <state>, when <action>, then <result>. -->

- **AC-1** (FR-1) — Given <state>, when <action>, then <observable result>.
- **AC-2** (FR-2) — Given <state>, when <action>, then <observable result>.
