# {{PROJECT_NAME}} — AI agent configuration (Specboot harness)

This project uses the **Specboot** spec-driven harness on top of **OpenSpec**.
The single source of truth for standards lives in `ai-specs/docs/`.

## Isolated workspace first (mandatory before editing code)

Before making **any** code edit, work in an isolated git worktree — never edit
directly on the shared checkout's branch. At the start of any task that will
change code, invoke the **`using-git-worktrees`** skill: it detects whether you
are already in an isolated workspace (if so, continue there — do not nest
another) and otherwise creates one per task/agent (e.g.
`git worktree add ../{{PROJECT_SLUG}}-<feature> -b feature/<feature>`).

- Consent is pre-granted by this instruction — do **not** re-ask before creating
  the worktree; just announce it and proceed.
- One worktree per task/agent, so parallel work stays isolated.
- Read-only work (answering questions, exploring, reviews) does **not** need a
  worktree — only create one once an edit is imminent.

## Load these first
@ai-specs/docs/base-standards.md

- Backend work → also read `ai-specs/docs/backend-standards.md`
- Frontend work → also read `ai-specs/docs/frontend-standards.md`
- Design / UX / UI work → also read `ai-specs/docs/ux-ui-standards.md`
- Testing work → also read `ai-specs/docs/testing-standards.md`
- Docs work → `ai-specs/docs/documentation-standards.md`

<!-- Add project-specific docs here as you create them, e.g.:
- API / data → `ai-specs/docs/api-spec.yml`, `ai-specs/docs/data-model.md`
- Setup / commands → `ai-specs/docs/development-guide.md`
- Deployment → `ai-specs/docs/deployment.md`
-->

## Agents (plan-only)
Adopt the relevant agent for planning before implementing:
- `.claude/agents/backend-developer.md` — backend plans
- `.claude/agents/frontend-developer.md` — frontend plans
- `.claude/agents/product-strategy-analyst.md` — product framing for new ideas
- `.claude/agents/spec-auditor.md` — read-only audit of the OpenSpec change before any code (see Spec gate)
- `.claude/agents/seo-copywriter.md` — landing copy audits + SEO rewrites (reads `ai-specs/docs/messaging.md`, which you provide)
- `.claude/agents/ux-ui-designer.md` — UX/UI design plans (flows, wireframes, states, a11y)

Agents read context from `.claude/sessions/context_session_{feature}.md` and write
plans to `.claude/doc/{feature}/`.

## Agents (execution-capable)
These run commands and mutate test files — they MUST work in an isolated git
worktree (`using-git-worktrees`):
- `.claude/agents/e2e-tester.md` — drives a real Chromium with Playwright for the E2E step; writes only `frontend/e2e/`.
- `.claude/agents/test-engineer.md` — authors AND executes unit/component tests. Write scope limited
  to test directories — never edits production code.

## Skills
Reusable workflows live in `ai-specs/skills/` (mirrored in `.claude/skills/`). Load the
matching `SKILL.md` automatically when a request matches its description.

## Spec-driven workflow (OpenSpec v1.7)
Typical flow:
`/enrich-us` → `/opsx:propose` → **`spec-auditor` (gate)** → `/opsx:apply` → **`test-engineer` (mandatory gate)** → `/adversarial-review` → `/opsx:archive` → `/commit`

> **Spec gate (enforced by a hook, not by good manners).** No code or test is written until an
> OpenSpec change is active, has `proposal.md`, `specs/**/spec.md` and `tasks.md`, and the
> `spec-auditor` agent approved it. After `/opsx:propose`, run `spec-auditor`, save its full report
> as `openspec/changes/<change>/reports/<YYYY-MM-DD>-<n>-spec-audit.md` (`<n>` = 1, 2, 3... one per audit run; the newest report counts; first line `Verdict: APPROVED`
> or `Verdict: CHANGES REQUIRED`), apply its corrections to the artifacts and re-run it until it
> says `APPROVED`. The `PreToolUse` hook `.claude/hooks/spec-gate.sh` blocks every edit of code or
> tests until then. Product or scope decisions the auditor raises go to the author, not to you.

> **Testing completion gate (mandatory).** A feature is NOT done until the `test-engineer`
> agent has authored and executed its tests and they are green. After `/opsx:apply` implements
> the code, you MUST invoke `test-engineer` before `/adversarial-review` or `/opsx:archive`.

OpenSpec commands live in `.claude/commands/opsx/`. Hooks (`.claude/hooks/`): `spec-gate.sh` (no code without an approved spec) and `verify-tests.sh` (the turn does not close with the suite red; set `SPECBOOT_TEST_CMD` in `.claude/settings.json`). OpenSpec config: `openspec/config.yaml`.
Harness overview: `.claude/HARNESS.md`. Parallel agents: `.claude/PARALLEL-AGENTS.md`.
