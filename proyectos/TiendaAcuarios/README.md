# TiendaAcuarios · referencia histórica

Caso práctico con el que el equipo probó por primera vez el flujo de trabajo con IA. Este archivo conserva el contexto y las lecciones de esa prueba. **No es una guía:** las reglas generales que salieron de aquí ya están, en versión genérica, en el [README](../../README.md), en la [guía del stack](../../docs/GUIA-STACK.md) y en la [plantilla `AGENTS-TEMPLATE.md`](../../AGENTS-TEMPLATE.md).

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
