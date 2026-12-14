---
description: Design system for the UI — principles, semantic tokens, typography, spacing, state model and accessibility baseline. Generic starting point: fill the tokens with your real design system.
alwaysApply: false
---

# UX / UI Standards (Design System)

> **Single source of truth for design.** The `ux-ui-designer` agent designs strictly within this
> file and never invents colours, spacing or components that are not written here. This is a
> generic starting point: replace the placeholders with your real design system.

## 1. Principles

- **Clarity first**: one primary action per screen, obvious visual hierarchy.
- **Consistency**: reuse existing components and tokens before creating new ones.
- **Every state designed**: loading, empty, error and success are part of the design, not an afterthought.
- **Accessible by default**: no information conveyed by colour alone.

## 2. Semantic tokens

Reference tokens by role, never by raw value. Define the real values in your theme file.

| Role | Purpose |
|---|---|
| `primary` | main actions and links |
| `surface` / `background` | containers and page background |
| `text` / `text-muted` | body and secondary text |
| `success` / `warning` / `destructive` | status feedback |

## 3. Typography and spacing

- Type scale: define 4–6 sizes (e.g. caption, body, subtitle, title) and use only those.
- Spacing scale: a single base unit (e.g. 4 px) and its multiples.

## 4. State model

Every data-driven view covers: **loading**, **empty**, **error** (with a retry path) and
**success**. Status is always shown with colour **and** an icon or label.

## 5. Accessibility baseline (WCAG AA)

- Contrast ≥ 4.5:1 for body text, ≥ 3:1 for large text and UI controls.
- Everything reachable and operable by keyboard, with a visible focus indicator.
- Semantic HTML first; `aria-*` only where semantics are not enough.
- Respect `prefers-reduced-motion`.
- Form fields have visible labels and errors linked via `aria-describedby`.
