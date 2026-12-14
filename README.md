# Specboot Harness (versión charla)

Harness de desarrollo **spec-driven** para Claude Code, montado sobre
[OpenSpec](https://github.com/Fission-AI/OpenSpec) e inspirado en
[LIDR specboot](https://github.com/LIDR-academy/lidr-specboot).

## Cómo empezar

Desde la raíz de tu proyecto:

```bash
curl -fsSL https://raw.githubusercontent.com/hectormadrigal-whitebox/specboot-harness/main/install.sh | bash
```

Pregunta el nombre del proyecto, copia el contenido de `harness/` y sustituye los `{{PROJECT_NAME}}`.
No sobrescribe archivos que ya existan (te los lista). Después, rellena el bloque `context:` de
`openspec/config.yaml` y adapta `CLAUDE.md` a tu proyecto.

### Adaptar tu `CLAUDE.md`

El instalador solo sustituye el nombre del proyecto. El resto es genérico y hay que ajustarlo:

- Añade el stack, los comandos para arrancar la app y para lanzar los tests, y las convenciones propias.
- Pon tu comando de tests en `SPECBOOT_TEST_CMD` (`.claude/settings.json`); el hook `verify-tests.sh` lo usa
  para impedir cerrar una tarea con los tests en rojo.
- Revisa los estándares de `ai-specs/docs/` y quita lo que no encaje con tu stack.

## Estructura

```
harness/
  CLAUDE.md                 reglas del proyecto (worktree obligatorio, estándares, flujo)
  .claude/
    agents/                 8 agentes: backend, frontend, ux-ui, spec-auditor, test-engineer, e2e-tester, product-strategy, seo
    skills/                 19 skills reutilizables
    commands/opsx/          comandos OpenSpec: propose, apply, update, sync, archive, explore
    HARNESS.md              idea central: los agentes planifican, el humano ejecuta
    PARALLEL-AGENTS.md
    hooks/                  spec-gate.sh (sin spec aprobada no hay código) y verify-tests.sh (no se cierra con tests en rojo)
    settings.json           modelo, permisos y cableado de los hooks
  .mcp.json                 (opcional) Playwright MCP para el e2e-tester
  ai-specs/                 fuente canónica, independiente de la herramienta
    agents/ skills/         espejo de .claude/agents y .claude/skills
    docs/                   standards base / backend / frontend / ux-ui / testing / documentation
  openspec/config.yaml      plantilla con el bloque context: a rellenar
```

## Por qué hay dos copias

`ai-specs/` es la fuente única; `.claude/` es el espejo que lee Claude Code (y `.cursor/` en
otros setups), de modo que varias herramientas pueden compartir los mismos agentes y skills. La skill
`sync-agent-symlinks` mantiene el espejo sincronizado.

## Flujo de trabajo

`/enrich-us` → `/opsx:propose` → **spec-auditor (gate)** → `/opsx:apply` → **test-engineer (gate obligatorio)**
→ **e2e-tester** → `/adversarial-review` → `/opsx:archive` → `/commit`

El **spec gate** es un hook, no una norma de cortesía: `spec-gate.sh` bloquea cualquier edición de
código o tests hasta que hay un change de OpenSpec con proposal, specs y tasks, y el `spec-auditor`
lo ha aprobado (`Verdict: APPROVED`). Los agentes **planifican, no implementan**: leen `.claude/sessions/context_session_{feature}.md`
y escriben el plan en `.claude/doc/{feature}/`. Todo cambio de código va en un git worktree
aislado (skill `using-git-worktrees`).

## Skills incluidas

adversarial-review code-auditing commit e2e-playwright enrich-us explain meta-prompt openspec-apply-change
openspec-archive-change openspec-explore openspec-propose openspec-sync-specs
openspec-update-change show-spec-working tdd-cycle test-coverage-audit update-docs
using-git-worktrees sync-agent-symlinks

## Créditos

Hecho por Héctor Madrigal (Whitebox), basado en [LIDR specboot](https://github.com/LIDR-academy/lidr-specboot).
