---
name: e2e-playwright
description: Use when executing end-to-end tests with Playwright in Chromium — driving real user journeys through the browser, validating success and error paths, verifying persistence, collecting evidence and cleaning up test data. Covers the mandatory E2E step in tasks.md.
---
# e2e-playwright Skill

Use it for the E2E step of a change. It is normally run by the `e2e-tester` agent.

## Instructions

You author and execute end-to-end tests that drive the real application through a browser
(Playwright + Chromium, specs under `frontend/e2e/`, or the Playwright MCP tools when available).
E2E is execution — the step is not done until the flow actually runs.

### Read first
1. `ai-specs/docs/testing-standards.md` §Test Pyramid + §Test Data & Cleanup — E2E is the thin top
   layer over critical flows; cleanup is part of "done".
2. `ai-specs/docs/frontend-standards.md` §Testing Standards — selectors, persistence, cleanup.
3. `ai-specs/docs/ux-ui-standards.md` — the state model, so assertions check the right rendered state.
4. The active OpenSpec change scenarios and any `.claude/doc/{feature_name}/` plan — the journeys
   and edge cases to cover.

### Setup (once per machine / project)
```bash
cd frontend
npm i -D @playwright/test
npx playwright install chromium
```
Minimal `frontend/playwright.config.ts`: `testDir: './e2e'`, one `chromium` project,
`use: { baseURL, screenshot: 'only-on-failure', trace: 'retain-on-failure' }`, and a `webServer`
entry (or start the services yourself) so the app is up before the tests.

### Method
1. **Start the environment** — backend + frontend. If you start them, stop them afterwards.
2. **Drive the journey** — reproduce the real user path end to end.
3. **Cover both paths** — success AND error/edge (validation, conflict, unauthorised, network failure).
4. **Select robustly** — `getByRole` / `getByLabel`, then `data-testid`; never brittle CSS.
5. **Wait properly** — web-first assertions and auto-waiting; no fixed sleeps.
6. **Verify persistence** — reload and confirm the state survived.
7. **Evidence** — screenshots and traces for failures and key assertions.
8. **Clean up** — remove created data, restore state, document what you restored.
9. **Report** — what ran, pass/fail with evidence, cleanup. Mark the `tasks.md` E2E item `[x]`
   only after it passes and data is restored.

### Rules
- Do not edit production code to make a flow pass — report the bug with evidence.
- Each test owns its data and is independent of the others.
- All spec names and descriptions in English.
