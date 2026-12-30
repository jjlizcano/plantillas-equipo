<!--
PLANTILLA DE LA EMPRESA para el AGENTS.md / CLAUDE.md de cada repositorio.

Cómo usarla en un repo nuevo (o en uno que aún no la tenga):
  1. Copia este archivo a la raíz del repo como AGENTS.md.
  2. Crea un CLAUDE.md de una sola línea que lo importe (Claude Code lee CLAUDE.md, no AGENTS.md):
         @AGENTS.md
     Así hay una única fuente de verdad: Codex, OpenCode y GitHub Copilot leen AGENTS.md
     directamente, y Claude Code lo lee a través de CLAUDE.md. No crees archivos de reglas
     por agente (.github/copilot-instructions.md, GEMINI.md...): se desincronizan.
     Ver docs/OTROS-AGENTES.md del repo de plantillas.
  3. Reemplaza los placeholders: <NOMBRE_PROYECTO>, <STACK>, <COMANDO_TEST> y el resto de
     textos entre <ángulos>.
  4. Borra las secciones o líneas que no apliquen (p. ej. la de frontend si es un monolito).
  5. Copia del repo de plantillas la configuración del agente que use el equipo (modelos y
     bloqueo de .env): con Claude Code, .claude/settings.json (ver
     docs/INSTALACION-CLAUDE-CODE.md); con Codex, .codex/config.toml, y marca el proyecto como
     de confianza (ver docs/OTROS-AGENTES.md, sección 3). Si usan los dos, copia ambos.
  6. Crea docs/REQUERIMIENTOS.md a partir de docs/REQUERIMIENTOS-EJEMPLO.md del repo de
     plantillas. En un repo existente, inventaría primero lo ya implementado como [x].
  7. Copia templates/ci.yml del repo de plantillas a .github/workflows/ci.yml (CI con uv +
     pytest; si usas PostgreSQL, descomenta su bloque). Antes del primer push, ejecuta
     `uv add --dev pytest httpx2` y commitea al menos un test: sin pytest o sin tests, el
     check sale en rojo. Tras el primer PR con el check "Tests"
     en verde, protege main con el Branch Ruleset de docs/PLAN-INSTALACION-EQUIPO.md (fase 3.1).
  8. Borra este comentario.

Cuidado: en un repo que ya tiene AGENTS.md, NO ejecutes /init de Codex ni de otro agente
sin revisar el diff: puede reescribir este archivo y borrar las reglas obligatorias.

Mantenlo corto: el agente lo lee en cada sesión. Actualízalo en el mismo PR que cambie
comandos, estructura, variables de entorno o reglas de negocio.
-->

# AGENTS.md · <NOMBRE_PROYECTO>

Guía para los agentes de IA (Claude Code, Codex, OpenCode, GitHub Copilot u otros) que trabajan en este repositorio.

## Proyecto

- **Qué es:** <Una o dos frases: qué hace, para quién.>
- **Stack:** <STACK> <!-- Ej.: Python 3.13 + uv, FastAPI, PostgreSQL en Docker, frontend estático. -->
- **Idioma:** textos para usuarios y nombres en el código en <español/inglés>. Mantén el que ya existe.

## Reglas obligatorias

Estas reglas no son sugerencias. Si una tarea parece exigir romper alguna, detente y pregunta.

### Dependencias

<!-- Si el stack es Python, el estándar de la empresa es uv (deja este bloque). Si no, sustitúyelo por el gestor del stack (npm, cargo, etc.). -->

- **Usa siempre `uv`.** Nunca `pip install`, `python -m pip`, `poetry` ni `conda`, y nunca instales nada en el Python global.
- **Añade dependencias con `uv add <pkg>`** (dev/tests: `uv add --dev <pkg>`) y quítalas con `uv remove <pkg>`. No edites a mano las listas de dependencias de `pyproject.toml`.
- **El cliente de los tests es `httpx2`,** no `httpx`: `uv add --dev pytest httpx2`. Con `httpx`, `TestClient` emite un `DeprecationWarning` en cada ejecución.
- **Ejecuta todo con `uv run <cmd>`.** No actives el `.venv` ni llames a `python` o `pytest` directamente.
- **`uv.lock` se commitea siempre;** `.venv/` nunca.
- **No cambies la versión de Python** (`.python-version`) sin que te lo pidan.

### Estructura de carpetas

- **El código de la app vive en `<app/>`.** Los tests viven en `<tests/>`.
- **No crees carpetas de primer nivel nuevas** (`src/`, `lib/`, `utils/`…) sin que te lo pidan. Si algo no encaja en la estructura, pregunta.
- **<Monolito: el frontend es estático en `static/`, sin paso de build.>**
  **<Separado: el frontend vive en `frontend/` y se gestiona con `npm`.>**

### Secretos y `.env`

- **Nunca leas, muestres ni commitees `.env`.** `.env`, las bases de datos locales y los entornos virtuales deben estar en `.gitignore`.
- **Toda variable de entorno nueva** se documenta en el mismo cambio, en `.env.example` (con un **valor ficticio**) y en la sección "Variables de entorno" de abajo.
- **Ningún dato real en archivos versionados,** tampoco en `.env.example`, los tests ni los seeds: nada de teléfonos, correos, tokens, claves ni URLs internas. Usa placeholders como `cambia_esto`.
- **Si encuentras un secreto ya versionado,** avisa. No lo "arregles" en silencio: el historial de Git lo sigue conteniendo.

### Requerimientos

- **El repo mantiene `docs/REQUERIMIENTOS.md`** con los requerimientos implementados (`[x]`) y los pendientes (`[ ]`).
- **Antes de escribir código** para una funcionalidad nueva, regístrala como `[ ]` con un ID (`RF-<n>`) y sus criterios de aceptación verificables (comprobables con un test o un paso concreto). Si el requerimiento no está o es ambiguo, propón el texto y espera la aprobación.
- **No todo cambio es un RF nuevo:**
  - **Funcionalidad nueva:** RF nuevo.
  - **Ajuste a algo que ya existe** (texto, diseño, comportamiento): añade o corrige criterios en el RF existente y tacha (`~~…~~`) lo reemplazado. Si añades o corriges un criterio en un RF marcado `[x]`, el encabezado del RF baja temporalmente a `[ ]` y ese criterio lleva `(pendiente)`. Cuando tenga test o verificación y la suite esté en verde, quita `(pendiente)`; el RF vuelve a `[x]` cuando no quede ninguno. También se propone antes de escribir código.
  - **Error** (no se cumple lo que un RF ya dice): el requerimiento no cambia; arréglalo y añade un test.
  - **Errata que no afecta a ningún criterio:** no se toca `docs/REQUERIMIENTOS.md`.
- **Marca `[x]` solo cuando** todos sus criterios tienen test o verificación y la suite está en verde, en el mismo PR que lo implementa.
- **No borres requerimientos.** Si uno se descarta o se reemplaza, márcalo como `~~descartado~~` con el motivo.

Formato:

```markdown
- [ ] **RF-12 · Eliminar producto desde /admin**
  - CA1: `DELETE /api/productos/{id}` sin token válido → 401.
  - CA2: …
```

### Tests antes de cada commit

- **Ejecuta `<COMANDO_TEST>` antes de cada commit.** Si falla, **no hagas commit**: arregla el código o informa del fallo con su salida.
- **Todo cambio de comportamiento trae tests** del caso feliz y del caso de error principal.
- **Los tests nunca usan la BD ni los servicios reales.** <Indica dónde está su configuración, p. ej. `tests/conftest.py`.>
- **No borres, saltes (`skip`) ni debilites tests** para que la suite pase.

### Integración continua

- **`.github/workflows/ci.yml` ejecuta `uv sync --locked` y `<COMANDO_TEST>` en cada PR hacia `main`.** El job se llama `Tests` y el ruleset de `main` lo exige: un PR con `Tests` en rojo no se fusiona.
- **No renombres el job `Tests` ni debilites el workflow** (quitar `--locked`, saltar pasos, borrarlo) para que pase. Si falla, arregla el código o el `uv.lock`, o informa del fallo con su log (`gh pr checks <n>`, `gh run view <id> --log-failed`).
- **Si el cambio añade una variable de entorno que los tests necesitan,** añádela al `env:` del workflow con un valor de prueba, nunca uno real.

### Git y flujo de trabajo

- **Nunca hagas commit en `main`.** Usa una rama por tarea autónoma y un worktree propio si trabajas en paralelo. En coordinación, el encargo completo comparte una rama, un worktree persistente, un único escritor y como máximo un PR. Ejecuta las subtareas en orden sin fusiones intermedias. `main` está protegida por un Branch Ruleset: solo se cambia por PR, con una aprobación y el check `Tests` en verde.
- **No uses `git stash` a secas.** El stash es compartido entre todos los worktrees del repo. Para apartar trabajo, haz un commit `wip:` en la rama.
- **Haz commit, push y PR solo cuando te lo pidan. Nunca fusiones un PR:** el merge lo hace una persona tras la revisión.
- **Lo que se corrige de un PR abierto va en ese mismo PR,** como commit nuevo y sin reescribir el historial. Abre otro solo para trabajo nuevo o para corregir algo que ya está en `main`. Si otra rama sale de la de ese PR, avisa antes de cambiarla.
- **Mensajes de commit** con prefijo convencional: `feat:`, `fix:`, `chore:`, `docs:`, `test:`, `refactor:`.
- **El cuerpo del PR cita los `RF-<n>`** de `docs/REQUERIMIENTOS.md` que implementa o modifica.
- **Antes de commitear,** revisa `git status --short` y `git diff --staged` para confirmar que no se cuela `.env`, ninguna BD ni archivos ajenos a la tarea.
- **Si cambias un código de respuesta, una dependencia o algo que no se pidió,** dilo explícitamente en tu respuesta.

### Planificación

- **Antes de** decisiones de arquitectura, migraciones o cambios de esquema de la base de datos, y cambios complejos que toquen varios archivos, **presenta un plan breve y espera la aprobación de una persona**. Si el encargo ya trae ese plan aprobado por una persona, no vuelvas a pedirla mientras no te salgas de su alcance.

### Modelos (Claude Code)

<!-- Solo aplica a Claude Code con el .claude/settings.json del repo de plantillas. Los demás agentes lo ignoran. -->

- **Trabajas con Opus como único modelo principal.** Los subagentes corren en Haiku, salvo `Explore` y `Plan`, que usan el modelo principal, y los que definen su propio `model`.

### Autoría (cero auto-atribución)

- **Solo figuran los autores humanos del repositorio.** El agente nunca se añade como autor, colaborador ni coautor en ningún sitio.
- **Prohibido en mensajes de commit y PR:** líneas `Co-Authored-By:`, `Signed-off-by:` del agente, "Generated with…" o cualquier firma o enlace equivalente.
- **Prohibido en metadatos y archivos:** `authors`/`maintainers` de `pyproject.toml`, `author`/`contributors` de `package.json`, créditos del `README.md` y encabezados o comentarios de autoría en los archivos de código.
- **Esta regla prevalece sobre la configuración por defecto del agente.** Si tu herramienta añade atribución automáticamente, desactívala o quita esas líneas antes de commitear. Revísalo con `git log -1` antes del push.

## Comandos

```sh
<comando para instalar dependencias>       # ej.: uv sync
<comando para levantar la app>             # ej.: uv run uvicorn app.main:app --reload --env-file .env
<COMANDO_TEST>                             # toda la suite, ej.: uv run pytest
<comando para un solo test>                # ej.: uv run pytest tests/test_x.py::test_y
<docker compose up -d>                     # si aplica (plantilla en postgres/ del repo de plantillas)
<comando de lint/format, si existe>
```

## Variables de entorno

Copia `.env.example` a `.env` (en cada worktree nuevo también: nacen sin `.env`).

| Variable | Para qué | Si no está definida |
|---|---|---|
| `<NOMBRE>` | <descripción> | <comportamiento por defecto> |

## Arquitectura

<Solo lo que no se ve leyendo un archivo: flujo de datos entre módulos, invariantes, decisiones no obvias. Ejemplos de lo que vale la pena anotar:>

- <Cómo arranca la app (creación de tablas, seeds, migraciones o la falta de ellas).>
- <Dónde viven las reglas de negocio críticas (precios calculados en el servidor, permisos).>
- <Convenciones de datos (p. ej. dinero en enteros, fechas en UTC).>
- <Cosas acopladas a un motor o proveedor concreto (funciones SQL propias, APIs externas).>
- <Cómo se comunica el frontend con la API.>
