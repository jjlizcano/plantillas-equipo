# Guía del stack

Referencia técnica del stack estándar del equipo: Python con uv, arquitectura de las apps, comandos esenciales y problemas conocidos. Los **flujos de trabajo** (Claude Code solo, y Orca + Claude Code en paralelo) están en el [README](../README.md).

---

## 1. Python con `uv`, nunca con `pip` global

**Por qué:**

- **Un entorno por proyecto.** Cada repo tiene su `.venv` y no se mezclan versiones entre proyectos ni con el Python del sistema.
- **Reproducible.** `uv.lock` fija la versión exacta de cada dependencia. El mismo `uv sync` deja el mismo entorno en todos los PCs, en CI y en Docker.
- **La versión de Python también se fija.** Va en `.python-version` (usamos 3.13), y uv la descarga si no la tienes.
- **Rápido.** uv instala en segundos, así que crear y destruir worktrees no cuesta nada.

`pip install` global rompe todo lo anterior: instala paquetes que nadie más tiene, no deja registro en el repo y produce el clásico "en mi máquina funciona".

**Uso:**

```sh
uv init --app --no-package mi-proyecto   # app sin src/ ni build-system (ver reglas abajo)
uv add fastapi sqlalchemy      # dependencia de la app (actualiza pyproject.toml + uv.lock)
uv add --dev pytest httpx      # dependencia solo de desarrollo/tests
uv sync                        # instala exactamente lo que dice uv.lock
uv run pytest                  # ejecuta cualquier comando dentro del entorno del proyecto
uv run uvicorn app.main:app --reload --env-file .env
```

**Reglas:**

- **No edites a mano** las dependencias en `pyproject.toml`. Usa siempre `uv add` o `uv remove`.
- **Commitea siempre `uv.lock`.** Nunca commitees `.venv/`.
- **No necesitas activar el entorno.** `uv run <comando>` ya usa el `.venv` correcto.
- **Apps que no se instalan.** Si el proyecto no es una librería instalable (una API o un servicio), no necesita `src/` ni `[build-system]`. Créalo con `uv init --app --no-package`: desde uv 0.12, `uv init` (incluso con `--app`) genera un paquete en `src/`. Si ya lo generó y lo borras, `uv` fallará porque sigue intentando construirlo: quita `[build-system]` y `[project.scripts]` y añade esto a `pyproject.toml`:

  ```toml
  [tool.uv]
  package = false
  ```

---

## 2. Secretos

- **`.env` va en `.gitignore` siempre,** desde el primer commit.
- **`.env.example` sí se versiona.** Lleva cada variable con un **valor ficticio**, por ejemplo `API_TOKEN=cambia_esto_en_produccion`.
- **Nunca pongas datos reales en archivos versionados,** tampoco en `.env.example`. Reemplazarlos en un commit nuevo **no basta**: siguen en el historial de Git. Para borrarlos de verdad hay que reescribir el historial. Si un secreto llega a GitHub, considéralo filtrado y cámbialo: rota el token o la clave.
- **Uvicorn no lee `.env` solo.** Arráncalo con `--env-file .env`.
- **Bases de datos locales** (`*.db`), logs y artefactos de build también van en `.gitignore`.

---

## 3. Arquitectura: monolito con `static/` o `frontend/` separado

| | **Monolito con `static/`** | **`frontend/` separado (Vite + React)** |
|---|---|---|
| Cuándo | MVPs, validación con clientes, paneles internos, demos de IoT | Productos core, UI compleja o con mucho estado, varias personas en el front |
| Stack | FastAPI sirve `index.html` + JS sin build + Tailwind por CDN | Vite + React (+ TypeScript), build propio, Tailwind compilado |
| Despliegue | Un solo proceso y un solo contenedor | Dos piezas: la API y los estáticos compilados (servidos por la API, Nginx o un CDN) |
| Tiempo hasta la primera versión | Horas | Días |
| Señales para migrar | El JS supera unos pocos archivos, hay rutas o estado compartido entre vistas, se necesitan tests de UI o la UI necesita trabajo offline | — |

**Monolito:**

```
app/            # FastAPI: main.py, models.py, schemas.py, database.py, config.py
static/         # index.html, admin.html, js/*.js
tests/
```

- Cada `*.html` lo sirve FastAPI en su ruta (`/`, `/admin`).
- Todo el contenido que venga de la BD y se inserte con `innerHTML` se escapa.
- Tailwind por CDN **necesita internet** y no se optimiza. Es aceptable para un MVP, no para producción a escala.

**`frontend/` separado:**

```
backend/  (o app/)    # FastAPI, solo /api/...
frontend/             # npm create vite@latest frontend -- --template react-ts
compose.yaml
```

- **En desarrollo,** Vite (`npm run dev`) redirige `/api` al backend con `server.proxy` en `vite.config.ts`. Así no hay problemas de CORS.
- **El contrato entre ambos** es el OpenAPI de FastAPI (`/docs`, `/openapi.json`). Los cambios de API se hacen en PRs que actualizan las dos partes o que mantienen compatibilidad hacia atrás.
- **Las dependencias de Node** se gestionan con `npm`, con `package-lock.json` commiteado. uv sigue siendo solo para Python.

**PostgreSQL:** cada proyecto lo levanta en Docker con la plantilla de [`postgres/`](../postgres/) (detalles en la [fase 2.2 del plan de instalación](PLAN-INSTALACION-EQUIPO.md#22-postgresql-por-proyecto)).

---

## 4. Comandos esenciales

| Herramienta | Comando | Para qué |
|---|---|---|
| **uv** | `uv init --app --no-package <nombre>` | Crear un proyecto nuevo (app, sin `src/`) |
| | `uv add <pkg>` / `uv add --dev <pkg>` | Añadir una dependencia de la app o de desarrollo |
| | `uv remove <pkg>` | Quitar una dependencia |
| | `uv sync` | Instalar exactamente lo que dice `uv.lock` |
| | `uv run <cmd>` | Ejecutar dentro del entorno del proyecto |
| | `uv run pytest` | Ejecutar los tests |
| | `uv run uvicorn app.main:app --reload --env-file .env` | Servidor de desarrollo |
| **git** | `git status --short` | Ver qué cambió (y que no haya secretos) |
| | `git diff --staged` | Revisar lo que se va a commitear |
| | `git commit -m "feat: ..."` | Hacer commit |
| | `git push -u origin <rama>` | Subir la rama |
| | `git pull --ff-only` | Actualizar `main` sin crear merges accidentales |
| | `git worktree list` | Ver todos los worktrees del repo |
| | `git worktree remove <ruta>` | Eliminar un worktree |
| **gh** | `gh auth status` | Comprobar la sesión de GitHub |
| | `gh repo create <org>/<repo> --private` | Crear el repo remoto (privado por defecto) |
| | `gh pr create --base main` | Abrir un PR |
| | `gh pr view <n>` / `gh pr checks <n>` | Ver el estado y el CI de un PR |
| | `gh pr merge <n> --merge --delete-branch` | Fusionar y borrar la rama remota |
| **claude** | `claude` / `claude doctor` | Abrir una sesión / diagnosticar la instalación |
| | `/init`, `/permissions`, `/status` | Generar `CLAUDE.md`, revisar permisos, ver cuenta y modelo |
| | `/model`, `/advisor`, `/usage` | Ver o cambiar el modelo principal y el asesor (Modo Advisor), ver el consumo |
| **orca** (🐧 `orca-ide`) | `orca worktree create --repo name:<repo> --name <tarea> --no-parent` | Nuevo espacio de trabajo |
| | `orca worktree list` | Listar espacios de trabajo |
| | `orca worktree rm --worktree name:<tarea> --delete-branch` | Eliminar un espacio de trabajo |
| **docker compose** | `docker compose up -d --build` | Levantar los servicios (reconstruyendo las imágenes) |
| | `docker compose ps` | Ver el estado de los servicios |
| | `docker compose logs -f <servicio>` | Seguir los logs |
| | `docker compose exec <servicio> sh` | Abrir una terminal dentro de un contenedor |
| | `docker compose down` | Parar los servicios (con `-v` también borra los volúmenes y sus datos) |

---

## 5. Problemas conocidos

- **Windows y Git Bash:** `curl` con tildes en el cuerpo (`-d '{"cliente":"José"}'`) envía el texto en cp1252 y FastAPI responde "error parsing the body". Para probar la API con texto en español, usa los tests, `/docs`, Bruno o un script de Python.
- **La consola de Windows muestra `P�rez`** aunque la BD guarde `Pérez` bien. Antes de concluir que hay un bug de codificación, verifica los datos con `ascii(...)` o leyendo directamente la BD.
- **Popups bloqueados:** el navegador bloquea las pestañas que se abren después de un `fetch`. Si un clic tiene que abrir otra pestaña, ábrela en el mismo clic, antes del `fetch`, y luego asígnale la URL.
- **Precios, stock y permisos siempre se calculan en el servidor.** Nunca confíes en los totales que envía el navegador.
