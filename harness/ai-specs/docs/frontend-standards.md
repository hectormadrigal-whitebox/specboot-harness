---
description: Frontend development standards — a React 18 + Vite + TypeScript client-side SPA. Covers project structure, coding conventions, the data layer, testing and workflow. Generic starting point: adapt it to your real stack.
globs: ["frontend/src/**/*.{ts,tsx}", "frontend/**/*.{test,spec}.{ts,tsx}", "frontend/tsconfig*.json", "frontend/vite.config.*", "frontend/package.json"]
alwaysApply: true
---

# Frontend Project Standards and Best Practices

> **Single source of truth for the frontend.** Agents must treat this file as authoritative and
> must **not** assume any framework or library that is not written here. This is a generic
> starting point: replace it with the real stack of `frontend/` when you install the harness.

## Table of Contents

- [Overview](#overview)
- [Technology Stack](#technology-stack)
- [Project Structure](#project-structure)
- [Coding Standards](#coding-standards)
- [Data Layer](#data-layer)
- [Testing Standards](#testing-standards)
- [Configuration Standards](#configuration-standards)
- [Performance Best Practices](#performance-best-practices)
- [Development Workflow](#development-workflow)

---

## Overview

The frontend is a **client-side Single-Page Application** — **React 18 + TypeScript (strict) +
Vite** — talking to the backend over HTTP (JSON). There is no server-side rendering: the app is
served as static assets and does all fetching in the browser.

It is organized **feature-first** under `frontend/src/features/`, with shared primitives in
`frontend/src/components/`, reusable stateful logic in `frontend/src/hooks/` and cross-cutting
helpers (HTTP client, formatting) in `frontend/src/lib/`.

## Technology Stack

- **React 18** — functional components and hooks only.
- **Vite** — dev server and build.
- **TypeScript (strict)** — every file `.ts`/`.tsx`, fully typed. Type gate: `tsc --noEmit`.
- **Testing**: Vitest (+ React Testing Library for components).
- **Anything else** (router, styling, state library) — add it here before using it.

## Project Structure

```
frontend/
├── index.html
├── package.json
├── src/
│   ├── main.tsx            # app entry
│   ├── App.tsx             # root component / routes
│   ├── config.ts           # env-driven config (import.meta.env)
│   ├── features/           # feature-first UI + logic
│   ├── components/         # shared presentational primitives
│   ├── hooks/              # reusable stateful logic
│   └── lib/                # HTTP client, formatting helpers
└── tests/                  # unit/component tests
```

## Coding Standards

- **Naming**: `PascalCase` components and types, `camelCase` functions and variables,
  descriptive names everywhere.
- **Components**: small, single-purpose, typed props; no business logic inside presentational
  components.
- **No `any`**: model data with explicit types, mirroring the backend schemas.
- **State**: keep it as local as possible; lift it only when several components need it.
- **Language**: code, comments and docs in English (see `base-standards.md` §2).

## Data Layer

- All backend calls go through one shared HTTP client in `src/lib/`; components never call
  `fetch` directly.
- Handle loading, error and empty states explicitly in every view that fetches data.

## Testing Standards

Follow TDD per `base-standards.md`. Cover success **and** error/edge paths.

- **Unit/component (Vitest + RTL)**: test behavior, not implementation; query by role, label
  or text; mock the HTTP client at the boundary, not `fetch` internals.
- **Naming**: descriptive test names stating the expected behavior; group with `describe`.

## Configuration Standards

- **TypeScript**: `strict: true`.
- **Environment variables** (Vite): expose only `VITE_`-prefixed vars via `import.meta.env`;
  provide `.env.example`. Never commit secrets.
- **ESLint/Prettier**: consistent style; CI fails on lint or type errors.

## Performance Best Practices

- **Code splitting** at the route level; lazy-load heavy views.
- **Memoize** (`useMemo`, `useCallback`) only where measured.
- **Avoid unnecessary re-renders**; keep dependency arrays correct.

## Development Workflow

- **Feature branches**, small focused commits in English.
- **Quality gate before merge**: lint clean, `tsc --noEmit` passes, all tests green, code
  reviewed.

---

This document is the authoritative frontend contract for the project. Keep it in sync with the
real stack; when a dependency or convention changes, update this file first.
