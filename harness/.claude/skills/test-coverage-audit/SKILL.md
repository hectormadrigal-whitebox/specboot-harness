---
name: test-coverage-audit
description: Use when the user wants to audit test coverage — find gaps against the project's coverage threshold and critical flows, and prioritize what to test next. Reports gaps; does not silently pad coverage with low-value tests.
author: LIDR.co
version: 1.0.0
---
# test-coverage-audit Skill

Use it when this workflow is required in the project.

## Instructions

You audit the test suite for real coverage gaps — not just the percentage number, but whether the behaviors that matter are actually tested. You produce a prioritized list of gaps; you do not pad coverage with trivial tests to hit a threshold.

### Read first
1. `ai-specs/docs/testing-standards.md` §Coverage Philosophy — coverage is a floor not a goal; prioritize by risk; every route needs an authorization test; critical flows need explicit tests.
2. `ai-specs/docs/backend-standards.md` §Testing Standards — the **90% target** across branches, functions, lines, statements; `pytest-cov`; the rule that every route must have an authorization test.
3. `ai-specs/docs/frontend-standards.md` §Testing Standards — the critical cases that MUST be covered (product-critical flows, success + error paths).

### Method
1. **Measure** — run coverage where available (`uv run pytest --cov` for backend; Vitest coverage for frontend). Record the actual numbers per module.
2. **Find structural gaps** — untested routes (especially authorization), services with no unit tests, uncovered error/edge branches, missing empty/error-state assertions on the frontend.
3. **Find critical-flow gaps** — the product-critical behaviors from the standards (core user flows, auth, error handling) that lack an explicit test, even if line coverage looks fine.
4. **Prioritize** — rank gaps by risk (auth > data integrity > core flow > edge > cosmetic), not by ease.
5. **Report** — for each gap: the module/behavior, why it matters, and the specific test to add. End with a short ordered to-do list.

### Rules
- Coverage percentage is a floor, not the goal — a green 90% with an untested core flow is still a failing audit; call it out.
- Do not recommend trivial tests purely to raise the number.
- Flag any route lacking an authorization test as a blocker.
- All findings in English.
