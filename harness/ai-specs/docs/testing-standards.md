---
description: Cross-cutting testing strategy — the test pyramid, the ownership model (who defines what to cover vs. who writes vs. who executes), the independence principle (the spec is the oracle, not the code), the mandatory testing completion gate, TDD discipline, and coverage philosophy. Single source of truth for testing STRATEGY; the per-stack mechanics live in backend-standards.md and frontend-standards.md.
alwaysApply: true
---

# Testing Standards (Strategy)

> **Single source of truth for testing strategy** — the *what & why & who* of testing. The
> *how* (frameworks, fixtures, selectors, thresholds) is per-stack and lives in
> [`backend-standards.md`](./backend-standards.md#testing-standards) (pytest + pytest-asyncio,
> `httpx AsyncClient`, `app.dependency_overrides`, 90% coverage) and
> [`frontend-standards.md`](./frontend-standards.md#testing-standards) (Vitest + RTL, Playwright,
> `data-testid`). This file owns the strategy that is common to both stacks.
>
> The `test-engineer` agent and the `tdd-cycle` / `test-coverage-audit`
> skills must treat this file as authoritative for strategy and defer to the per-stack docs for
> mechanics.

## Table of Contents

- [Test Pyramid](#test-pyramid)
- [Ownership Model](#ownership-model)
- [Independence: the spec is the oracle](#independence-the-spec-is-the-oracle)
- [Mandatory Completion Gate](#mandatory-completion-gate)
- [TDD Discipline](#tdd-discipline)
- [Coverage Philosophy](#coverage-philosophy)
- [Test Data & Cleanup](#test-data--cleanup)

---

## Test Pyramid

Favor many fast unit/component tests, fewer integration/endpoint tests, and a thin layer of
end-to-end tests over the real critical flows.

- **Unit / component** — the bulk. Backend: services with a mocked `AsyncSession`. Frontend:
  components with RTL, the HTTP client mocked at the boundary.
- **Integration / endpoint** — in-process app (`httpx AsyncClient` + `ASGITransport`), real
  wiring, fakes swapped via `app.dependency_overrides`.
- **End-to-end** — Playwright over the product-critical journeys only (create → conflict → resolution). E2E is expensive; keep it to flows that must not break.

Mock only at the declared boundaries — never mock the thing under test.

## Ownership Model

Testing responsibility is split by layer, not by "tests belong to one agent":

| Concern | Owner |
|---|---|
| **What to cover** — acceptance criteria, edge cases, what to mock | OpenSpec specs (primary) + `backend-developer` plans (secondary) |
| **Writing** the test code | `test-engineer` |
| **Implementing** production code (green) | the parent/implementer |
| **Executing** tests + coverage + curl/E2E + cleanup | `test-engineer` |

The dev agents are plan-only; they specify *what* must be true. The `test-engineer` is
execution-capable and owns *how* it is asserted and *that it passes*. Its write scope is limited
to test locations (`backend/tests/`, `frontend/test/`, `frontend/e2e/`) — it never edits
production code.

## Independence: the spec is the oracle

Tests exist to catch the implementer's bias — so the tester must not inherit it.

- **Derive expected behavior from the OpenSpec specs first** (the change's `proposal.md`,
  `specs/**` requirements and their `#### Scenario:` blocks, `tasks.md` acceptance criteria),
  then from the dev-agent plans. Every scenario should map to at least one test.
- **When spec and code disagree, the spec wins.** Write the test to assert what the spec
  requires and let it fail against the code — a red test here is a real finding, not a mistake
  to "fix" by matching the implementation.
- **Never reverse-engineer assertions from current output.** Do not run the code, observe what
  it returns, and encode that as the expected value — that only proves the code equals itself.
- **Plans are a floor, not a ceiling.** Add the edge cases, error paths and negative/
  authorization cases the specs imply even if no plan mentioned them.
- If a spec is ambiguous or silent on a behavior that must be asserted, STOP and flag it — that
  gap is itself a finding, not something to guess.

## Mandatory Completion Gate

**A feature is NOT done until its tests are authored, executed, and green.**

In the spec-driven flow, after `/opsx:apply` implements the code, the `test-engineer` MUST be
invoked before `/adversarial-review` or `/opsx:archive`. No change is closed with untested code.
The gate is satisfied only when the required unit/component **and** E2E tests pass and test data
is cleaned up. The agent reports honestly: failing tests are reported with evidence, never
hidden or worked around.

See CLAUDE.md → *Spec-driven workflow* for where the gate sits in the pipeline.

## TDD Discipline

Per base-standards §1 (baby steps, one at a time):

1. **RED** — write the smallest test for the next behavior and run it to see it fail for the
   right reason (not an import/collection error).
2. **GREEN** — the minimum production code to pass (written by the parent/implementer, not the
   `test-engineer`).
3. **REFACTOR** — clean up with the suite green; behavior unchanged.

A test that has never been observed to fail is not trusted. One behavior per cycle; keep the
diff focused. Follow AAA (Arrange–Act–Assert); name tests by behavior, not implementation.

## Coverage Philosophy

- The per-stack numeric target (90% for backend across branches/functions/lines/statements) is
  a **floor, not the goal**. A green 90% with an untested core flow is still a failing
  audit.
- **Every route must have an authorization test** — a missing one is a blocker.
- Do not pad coverage with trivial tests to hit a number. Prioritize by risk:
  auth > data integrity > core flow > edge > cosmetic.
- The product-critical behaviors (core user flows, auth, error handling) must each have an explicit test even when line coverage already looks satisfied.

## Test Data & Cleanup

Every test that performs CREATE/UPDATE/DELETE must restore state afterwards — leave the database
and environment exactly as found. Manual curl coverage (GET/POST/PUT-PATCH/DELETE + error cases)
and Playwright E2E both include cleanup as part of "done" (CLAUDE.md §7.4/§7.5). If a required
service must be started to run a test, the tester starts and stops it — this is never delegated
to the user.
