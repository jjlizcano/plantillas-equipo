# TiendaAcuarios · caso práctico

Caso práctico con el que el equipo probó por primera vez el flujo de trabajo con IA. El proyecto (`tienda-acuarios`) **sigue en desarrollo**: este archivo conserva el contexto, las lecciones de la primera prueba y el plan siguiente. Las reglas generales están, en versión genérica, en el [README](../../README.md), en la [guía del stack](../../docs/GUIA-STACK.md) y en la [plantilla `AGENTS-TEMPLATE.md`](../../AGENTS-TEMPLATE.md).

## El proyecto

- **Qué era:** una tienda online de acuarios con carrito y pedido por WhatsApp, más un panel de administración.
- **Stack:** Python 3.13 con uv, FastAPI, SQLite, pytest, frontend estático en `static/` (HTML + JS sin build + Tailwind por CDN).
- **Arquitectura:** monolito.

  ```
  app/            # FastAPI: main.py, models.py, schemas.py, database.py, config.py
  static/         # index.html, admin.html, js/*.js
  tests/
  ```

- **Herramientas:** Git/GitHub CLI, Orca con un worktree por feature (p. ej. `feat/carrito-whatsapp`) y Claude Code como agente.
- **Convenciones de datos:** precios en COP como enteros, calculados en el servidor.

## Lecciones aprendidas

| Qué pasó | Qué aprendimos | Dónde quedó la regla |
|---|---|---|
| `uv init` generó un paquete en `src/` que la app no usaba. Al borrarlo, `uv` falló porque seguía intentando construirlo. Se arregló quitando `[build-system]` y `[project.scripts]` y añadiendo `[tool.uv] package = false` | Las apps se crean con `uv init --app --no-package` | [Guía del stack §1](../../docs/GUIA-STACK.md#1-python-con-uv-nunca-con-pip-global) |
| Se subió un número de teléfono real en `.env.example` y luego se reemplazó, pero **sigue en el historial de Git** | Ningún dato real en archivos versionados; un commit nuevo no borra el historial | [Guía del stack §2](../../docs/GUIA-STACK.md#2-secretos) y [plantilla](../../AGENTS-TEMPLATE.md) |
| Abrir `wa.me` después de un `fetch` lo bloqueaba el navegador | La pestaña se abre en el mismo clic, antes del `fetch` | [Guía del stack §5](../../docs/GUIA-STACK.md#5-problemas-conocidos) |
| `curl` desde Git Bash con tildes en el cuerpo fallaba con "error parsing the body"; la consola mostraba `P�rez` | Probar la API con tests, `/docs` o Bruno; verificar datos con `ascii(...)` | [Guía del stack §5](../../docs/GUIA-STACK.md#5-problemas-conocidos) |
| Los worktrees nuevos de Orca arrancaban sin `.env`, sin `.venv` y sin la BD SQLite | Preparar cada worktree al crearlo | [README, Flujo 2 §2.2](../../README.md#22-reglas-críticas-de-los-worktrees) |
| `gh pr merge --delete-branch` no borraba la rama local mientras su worktree existía | Cerrar el worktree al terminar la tarea | [README, Flujo 2 §2.6](../../README.md#26-cierra-el-worktree) |

## Flujo de trabajo vigente

Desde esta fase, `tienda-acuarios` aplica dos reglas nuevas de la [plantilla](../../AGENTS-TEMPLATE.md), que se copian a su `AGENTS.md`:

- **Cero auto-atribución.** Solo figuran autores humanos en commits, PRs, `pyproject.toml`, `README.md` y encabezados de archivo. Ningún agente se añade como autor ni con `Co-Authored-By`.
- **Requerimientos primero.** El repo mantiene `docs/REQUERIMIENTOS.md` ([formato](../../docs/REQUERIMIENTOS-EJEMPLO.md)). Cada funcionalidad se registra como `[ ]` con criterios de aceptación verificables antes de escribir código y se marca `[x]` en el PR que la implementa, con la suite en verde.

## Plan siguiente

Cada fase va en su propia rama y su propio PR (o worktree de Orca), termina con `uv run pytest` en verde y la revisa otra persona.

| Fase | Rama | Qué se hace | Decisión tomada |
|---|---|---|---|
| 0 · Preparar el repo | `docs/requerimientos` | Copiar las reglas nuevas al `AGENTS.md` del proyecto y revisar que no haya auto-atribución en `pyproject.toml`, `README.md`, encabezados ni `git log` (si la hay en el historial, se informa y no se reescribe) | — |
| 1 · Inventario | `docs/requerimientos` | Crear `docs/REQUERIMIENTOS.md` con lo ya implementado como `[x]`: catálogo con filtro y búsqueda sin tildes, crear y editar productos, pedidos con precios del servidor y descuento atómico de stock, enlace de WhatsApp, token de admin opcional, semilla y páginas. Cada criterio se cruza con su test; los que no tengan test quedan `[ ]` hasta cubrirlos | — |
| 2 · Migraciones | `chore/alembic` | Introducir Alembic (`uv add alembic`). Migración base que refleje el esquema actual y se pueda marcar como aplicada (`alembic stamp`) en las BD SQLite existentes sin perder datos. Usar el modo *batch* de Alembic, porque SQLite no admite la mayoría de `ALTER TABLE` | Alembic, en local y en producción |
| 3 · RF-10 Eliminar productos | `feat/eliminar-producto` | Borrado lógico: columna `activo` (migración con valor por defecto `true` para los productos existentes). `DELETE /api/productos/{id}` lo desactiva y existe una forma de reactivarlo. El catálogo público oculta los inactivos; el admin los ve. Botón con confirmación en `/admin`. Los pedidos con ese producto conservan su historial | Borrado lógico (`activo`), no físico: `pedido_items` apunta a `productos` con FK |
| 4 · RF-11 Categorías dinámicas | `feat/categorias` | Tabla `categorias` con CRUD en `/admin`: crear, renombrar y eliminar solo si no tiene productos (409 si los tiene). Migración que crea la tabla, siembra las categorías actuales más las nuevas y enlaza los productos existentes. La validación de `categoria` pasa de la lista fija de `config.py` a la BD | Tabla en BD, no lista fija |

Decisiones de la fase 4:

- **Semilla de categorías:** las cinco actuales (Iluminación, Filtros, Sustratos, Acondicionadores, Accesorios) más Alimentos, Peces, Plantas naturales, Urnas y Acuarios, Calefacción y Aireación, y Medicamentos y Tests. Después se ajustan desde `/admin`.
- **Productos inactivos:** también impiden eliminar su categoría (`409 Conflict`), para mantener íntegra la llave foránea y poder reactivarlos sin problemas.
