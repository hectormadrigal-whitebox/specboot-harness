# Harness de desarrollo con agentes (spec-driven) — {{PROJECT_NAME}}

Inspirado en [LIDR specboot ](https://github.com/LIDR-academy/lidr-specboot),
adaptado al stack real de este repo (ver `ai-specs/docs/base-standards.md`).

## Idea central

Los agentes **planifican, no implementan**. Cada agente especializado lee el
contexto de la feature, estudia los patrones existentes del repo y escribe un
**plan de implementación** en `.claude/doc/`. Un humano (o el agente principal)
ejecuta el plan. Esto mantiene las decisiones de arquitectura explícitas y
revisables antes de escribir código.

## Agentes disponibles (`.claude/agents/`)

| Agente | Rol | Escribe en |
|---|---|---|
| `product-strategy-analyst` | Enmarca la idea: problema, usuarios, valor, MVP | `.claude/doc/{feature}/product-strategy.md` |
| `backend-developer` | Plan por capas para `backend/` | `.claude/doc/{feature}/backend.md` |
| `frontend-developer` | Plan para `frontend/` | `.claude/doc/{feature}/frontend.md` |
| `spec-auditor` | Audita la spec (solo lectura) y emite veredicto `APPROVED` / `CHANGES REQUIRED` | `openspec/changes/{change}/reports/*-spec-audit.md` |
| `test-engineer` | Escribe y ejecuta tests unitarios/componente/integración | tests del repo |
| `e2e-tester` | E2E en Chromium real con Playwright, con evidencias | `frontend/e2e/` |
| `ux-ui-designer` | Flujos, wireframes, estados y accesibilidad | `.claude/doc/{feature}/design.md` |
| `seo-copywriter` | Auditoría y reescritura de copy + SEO | `.claude/doc/{page}/seo.md` |

## Flujo de trabajo

1. **Contexto** — crea `.claude/sessions/context_session_{feature}.md` con el
   objetivo de la feature, restricciones y enlaces relevantes. Es la fuente de
   verdad compartida que todos los agentes leen primero.
2. **Estrategia (opcional)** — para ideas nuevas, lanza `product-strategy-analyst`.
   Después `/opsx:propose` y **`spec-auditor`**: hasta que su informe diga `Verdict: APPROVED`, el hook
   `spec-gate.sh` impide escribir código o tests.
3. **Planificación** — lanza `backend-developer` y/o `frontend-developer` (con `ux-ui-designer` antes si hay interfaz nueva). Cada uno estudia
   el código existente y escribe su plan en `.claude/doc/{feature}/`.
4. **Revisión humana** — revisa los planes; ajusta el `context_session` si hace falta
   y vuelve a lanzar los agentes.
5. **Implementación** — ejecuta los planes (manualmente o con el agente principal),
   luego valida con los comandos de test del proyecto.

## Cómo invocarlos

En Claude Code puedes pedir explícitamente: _"usa el agente backend-developer para
planear la feature X"_, o dejar que el agente principal delegue automáticamente
según la descripción de cada agente.

## Convención de nombres

`{feature_name}` es un slug en kebab-case, p.ej. `google-reviews-request`. Usa el
mismo slug para el `context_session_` y para la carpeta bajo `.claude/doc/`.
