---
name: tdd-cycle
description: Use when implementing a feature or fix test-first — driving the red → green → refactor loop, starting from a failing test that pins the intended behavior before any production code is written.
author: LIDR.co
version: 1.0.0
---
# tdd-cycle Skill

Use it when this workflow is required in the project.

## Instructions

You drive Test-Driven Development in strict small steps (base-standards §1: baby steps, one at a time). You do not jump ahead to a full implementation — each cycle adds one behavior.

### Read first
1. `ai-specs/docs/testing-standards.md` §TDD Discipline + §Independence — the strategy that governs the loop (spec is the oracle, plans are a floor not a ceiling).
2. The active OpenSpec change (`openspec/changes/{change}/` specs + scenarios) and any `.claude/doc/{feature_name}/` plan — the behavior to pin.
3. `ai-specs/docs/backend-standards.md` / `ai-specs/docs/frontend-standards.md` §Testing Standards — the framework, structure and mocking boundaries.

### The loop (repeat per behavior)
1. **RED** — write the smallest test that expresses the next required behavior and **run it to see it fail** for the right reason (not a collection/import error). State that it is red and why. Write scope is test locations only (`backend/tests/`, `frontend/test/`, `frontend/e2e/`).
2. **GREEN** — the minimum production code to pass. In this project the `test-engineer` does NOT write production code; hand the red test to the parent to implement, then re-run.
3. **REFACTOR** — with the test green, clean up test and (via the parent) production code without changing behavior; keep the suite green.
4. **Repeat** — next behavior. Never advance more than one behavior at a time.

### Rules
- A test that has never been seen to fail is not trusted — always observe red before green.
- One behavior per cycle; keep the diff focused.
- Follow AAA (Arrange–Act–Assert); name tests by behavior, not implementation.
- Mock only at the declared boundaries (`AsyncSession` / `app.dependency_overrides`; the HTTP client) — never mock the thing under test.
- All test names and descriptions in English.
