# Otros agentes: Codex, OpenCode y GitHub Copilot

Los flujos del [README](../README.md) funcionan con cualquier agente de IA. Las reglas (rama por tarea autónoma o por encargo completo, worktrees, tests antes del commit, PR revisado por otra persona) son las mismas. Esta guía cubre lo que cambia por agente: **instalación, inicio de sesión, qué archivo de instrucciones lee y cómo proteger `.env`**.

Claude Code tiene su propia guía: [`INSTALACION-CLAUDE-CODE.md`](INSTALACION-CLAUDE-CODE.md).

> Estos CLIs cambian rápido. Si un comando de aquí falla, prevalece la documentación oficial enlazada en cada sección; actualiza esta guía en un PR.

---

## 1. Resumen

| | **Claude Code** | **Codex** (OpenAI) | **OpenCode** | **GitHub Copilot CLI** |
|---|---|---|---|---|
| Lee `AGENTS.md` | Vía `CLAUDE.md` con `@AGENTS.md` | ✅ | ✅ (si no hay, lee `CLAUDE.md`) | ✅ (también `CLAUDE.md`: recibe las reglas dos veces, ver [§5](#copilot-cli)) |
| Genera instrucciones con `/init` | ✅ (`CLAUDE.md`) | ✅ (`AGENTS.md`) | Ver su documentación | No documentado |
| Inicio de sesión | `claude` → navegador | `codex` → *Sign in with ChatGPT* | `/connect` dentro de la TUI | `/login` dentro de la sesión |
| Permisos | `.claude/settings.json` | `.codex/config.toml` (proyecto de confianza) | `opencode.json` | Flags `--allow-tool` / `--deny-tool` |
| Bloquear la **lectura** de `.env` | ✅ `Read(./.env)` | ✅ con *permission profiles* | ✅ `*.env` y `*.env.*` | ❌ no documentado: ver [§5](#copilot-cli) |

**Por qué funciona con todos:** la plantilla [`AGENTS-TEMPLATE.md`](../AGENTS-TEMPLATE.md) deja las reglas en `AGENTS.md`, que es el formato que leen Codex, OpenCode y Copilot. `CLAUDE.md` es solo una línea, `@AGENTS.md`, para Claude Code. No hace falta mantener un archivo de instrucciones por agente.

---

## 2. Reglas comunes, uses el agente que uses

1. **Las reglas del repo viven en `AGENTS.md`.** No crees `.github/copilot-instructions.md`, `GEMINI.md` ni otros archivos con reglas propias: se desincronizan. Si un agente necesita su archivo, que solo remita a `AGENTS.md`.
2. **Cuidado con `/init` en un repo que ya tiene `AGENTS.md`.** El `/init` de Codex (y el de otros agentes) **crea o reescribe `AGENTS.md`**. En un repo existente no lo ejecutes. Si lo haces, revisa el `git diff` y conserva todas las reglas obligatorias de la plantilla.
3. **Protege `.env` en la configuración del agente** y no solo en `AGENTS.md`: las instrucciones se pueden ignorar, los permisos no. Si el agente no permite bloquear archivos concretos (es el caso de Copilot CLI, que además lee sin pedir permiso), sigue las medidas de su sección: [§5](#copilot-cli).
4. **El agente nunca fusiona PRs** ni hace push sin que se lo pidas. Está en la plantilla, y vale para todos.
5. **En Orca,** elige el agente en **⚙️ (engranaje, abajo a la izquierda) → Configuración / Settings**, o al crear el worktree con `--agent <id>` (p. ej. `--agent codex`). Para los demás, usa el id que muestra Orca en su selector de agentes.

---

## 3. Codex (OpenAI)

Documentación: <https://learn.chatgpt.com/docs/codex/cli>

**Instalar:**

- 🐧🍎 y 🪟 con WSL:

  ```bash
  curl -fsSL https://chatgpt.com/codex/install.sh | sh
  ```

- 🪟 **Windows nativo:** Codex funciona en Windows sin WSL, con su propio sandbox. Usa el método de instalación para Windows de la documentación oficial.

**Iniciar sesión:** ejecuta `codex` dentro del repo y elige *Sign in with ChatGPT* con la cuenta autorizada para el proyecto, de la empresa o personal. **Si la cuenta es personal, es obligatorio** desactivar antes el uso de tus conversaciones y tu código para entrenar modelos (*opt-out*) en la configuración de privacidad de OpenAI.

**Instrucciones:** lee `AGENTS.md` desde la raíz del repo hasta la carpeta actual, más un `~/.codex/AGENTS.md` global. **No lee `CLAUDE.md`**, así que en los repos de la empresa las reglas tienen que estar en `AGENTS.md` (como indica la plantilla).

**Permisos:** el repo de plantillas trae [`.codex/config.toml`](../.codex/config.toml), con los modelos del equipo y el bloqueo de `.env`. Cópialo a la raíz de cada repo, igual que `.claude/settings.json`:

```toml
model = "gpt-6.3-astra"                # modelo principal
approval_policy = "on-request"         # pide aprobación cuando la necesita
default_permissions = "equipo"         # perfil de permisos de abajo

[agents]
default_subagent_model = "gpt-6-luna"  # modelo de los subagentes

[permissions.equipo]
description = "Escribe en el repo y no lee .env."
extends = ":workspace"                 # lee y escribe dentro del repo

[permissions.equipo.filesystem]
glob_scan_max_depth = 8                # hasta qué profundidad busca los .env

[permissions.equipo.filesystem.":workspace_roots"]
"**/*.env" = "deny"
"**/.env.local" = "deny"
"**/.env.production" = "deny"

[shell_environment_policy.set]
UV_CACHE_DIR = ".uv-cache"             # sin esto, `uv run pytest` falla en el sandbox
```

Si tu cuenta no ofrece alguno de los dos modelos, pregunta al equipo antes de cambiarlos.

**Marca el proyecto como de confianza.** Si no lo es, Codex **ignora `.codex/config.toml` sin avisar**: usa solo tu configuración personal y puede leer `.env` (lo hemos reproducido). Para marcarlo, abre `codex` en el repo y acepta la pregunta de confianza, o lánzalo una vez con `codex exec --trust`. Ojo: según la ayuda de Codex, `--trust` también da confianza a los comandos MCP del proyecto, que se ejecutan fuera del sandbox; revisa antes la configuración MCP del repo. Queda guardado en tu `~/.codex/config.toml`, con la ruta del repo:

```toml
[projects.'c:\ruta\al\repo']
trust_level = "trusted"
```

Cada carpeta tiene su propia entrada: un worktree puede no ser de confianza aunque el repo principal sí lo sea (al lanzar Codex en una terminal, Orca suele añadir la entrada del worktree si tiene activada la confianza de espacios de trabajo; en sus chats no lo hemos comprobado), así que compruébalo también en cada worktree. **Para comprobarlo:** dentro de `codex`, escribe `/status` y abre la pestaña *Configuration*: debe decir `Permissions: Profile equipo` y el modelo `GPT-6.3-Astra`. Sin gastar cupo, `codex doctor` en el repo debe mostrar `model gpt-6.3-astra` y `denied-read rules 3`; si muestra `<default>` y `0`, Codex no está usando la configuración del repo.

**No lo combines con `sandbox_mode`.** La documentación de Codex dice que los perfiles de permisos (`default_permissions` y `[permissions]`) no se combinan con los ajustes antiguos (`sandbox_mode`, `[sandbox_workspace_write]` o `--sandbox`): si aparece uno de ellos, Codex usa los antiguos e ignora el perfil. En nuestras pruebas, un `sandbox_mode` del usuario no anuló el bloqueo del repo, pero no cuentes con ello: **quita `sandbox_mode` de tu `~/.codex/config.toml`** y no lances Codex con `--sandbox`. Nunca uses `danger-full-access`, `--yolo` ni `--dangerously-bypass-approvals-and-sandbox`.

**Qué se bloquea y qué no:**

- Solo los nombres listados: `.env`, cualquier `*.env`, `.env.local` y `.env.production`. Si el proyecto usa otro (`.env.staging`, por ejemplo), añade su línea. `.env.example` se puede leer.
- Solo hasta 8 carpetas de profundidad (`glob_scan_max_depth`). Más abajo no hay protección.
- **No uses `"**/.env.*"`:** bloquea también `.env.example`, y no se puede reabrir.
- El bloqueo se calcula **al arrancar cada proceso**. Un `.env` creado después sigue siendo legible para un proceso ya abierto: crea los `.env` antes de abrir Codex, o ábrelo de nuevo.
- **En Windows**, el bloqueo necesita el sandbox `mxc` o `elevated`; `unelevated` no admite denegar lecturas. `codex doctor` muestra cuál usas (`sandbox backend`) y si su instalación falló (`sandbox provisioning failed`).
- Los **subagentes** heredan los permisos de la sesión que los lanza; el archivo de un subagente no puede cambiarlos. En nuestras pruebas, el subagente usó `gpt-6-luna` y respetó el bloqueo.

**Git y `uv` dentro del sandbox:**

- `git add` y `git commit` **piden aprobación**, porque `.git` es de solo lectura dentro del sandbox. En una sesión interactiva, acéptala. En `codex exec` no se puede aprobar, así que fallan. Es intencionado: no añadas reglas que permitan Git sin preguntar. En nuestras pruebas, el commit aprobado solo funcionó con el sandbox `mxc`. Con `elevated` falló al aprobarlo (`helper_unknown_error: setup refresh had errors`) por una instalación rota del sandbox en ese equipo, que `codex doctor` ya señalaba (`sandbox provisioning failed`). Si te pasa, repara la instalación o prueba `mxc`.
- `UV_CACHE_DIR = ".uv-cache"` deja la caché de `uv` dentro del repo, donde el sandbox puede escribir; con la caché normal, `uv run pytest` falla. `uv` crea en esa carpeta su propio `.gitignore`, así que no ensucia Git. Si `uv` necesita descargar paquetes, Codex puede pedir aprobación, porque el sandbox no tiene red.

**Perfiles personales:** el `.codex/config.toml` del repo prevalece sobre un perfil cargado con `--profile`. Para imponer otro valor hay que pasarlo al lanzar Codex: con su opción propia si existe (`--model`, por ejemplo) o con `-c clave=valor`. En Codex 0.179.0, la ayuda marca `-c` como *Deprecated* y recomienda una opción propia o el `config.toml`; de momento sigue funcionando.

**En Orca:** el bloqueo de `.env` depende del modo de permisos de Codex que elijas en Orca, porque cada modo añade opciones distintas al lanzarlo (según el código de Orca 1.4.317). Los modos están en **Configuración → Agentes → Permisos de agentes** (en inglés, *Agent permissions*). **Ojo: el modo predeterminado de Orca es *Acceso total*,** así que con la instalación por defecto Codex se lanza sin sandbox y `.env` **no** queda bloqueado. En una terminal, eso es `--dangerously-bypass-approvals-and-sandbox`; en los chats de Orca, la política de aprobación `never` con el sandbox `danger-full-access`.

| Modo en Orca | Opciones que añade (en terminal, salvo que se indique) | ¿`.env` bloqueado? |
|---|---|---|
| *Usar la configuración propia de Codex* (*Use Codex's own settings*) | Ninguna de permisos; solo `--no-daemon` y variables con `-c shell_environment_policy.set.ORCA_...` (y `SSH_CONNECTION`) | **Sí.** Es el único modo que hemos probado: `.env` y `.env.local` dieron «Acceso denegado» |
| *Pedir aprobación* (*Ask*) | `-a on-request -s read-only -c approvals_reviewer=user` | **No cuentes con ello.** `-s` es el ajuste antiguo de sandbox: según la documentación, con él Codex ignora el perfil `equipo`. Sin probar |
| *Aprobar por mí* (*Auto*) | `--approve-for-me` | **No cuentes con ello.** Deducción nuestra, sin probar: la ayuda de Codex dice que usa el sandbox antiguo `workspace-write`, que según la documentación ignora el perfil; además, las aprobaciones las decide un revisor automático, no tú |
| *Acceso total* (*Full access*; predeterminado en Orca) | Terminal: `--dangerously-bypass-approvals-and-sandbox`. Chats: aprobación `never` y sandbox `danger-full-access` | **No.** Quita el sandbox y el bloqueo |

Con Codex, elige a propósito **Configuración → Agentes → Permisos de agentes → Usar la configuración propia de Codex** (no viene así por defecto), no añadas argumentos propios de sandbox y comprueba con `/status` que dice `Profile equipo`.

---

## 4. OpenCode

Documentación: <https://opencode.ai/docs/>

**Instalar:**

```bash
curl -fsSL https://opencode.ai/v2/install | bash   # 🐧🍎
brew install anomalyco/tap/opencode-v2             # 🍎 / 🐧 con Homebrew
npm install -g @opencode/cli                       # cualquier sistema con Node.js
```

🪟 OpenCode no se distribuye por gestores de paquetes de Windows: descarga el `.zip` (x64 o ARM64) desde su documentación, o usa `npm`.

**Iniciar sesión:** abre `opencode` y usa `/connect` para conectar el proveedor de modelos autorizado para el proyecto, con una cuenta de la empresa o personal. **Si la cuenta es personal, es obligatorio** desactivar antes el uso de tus conversaciones y tu código para entrenar modelos (*opt-out*) en la configuración de privacidad de ese proveedor.

**Instrucciones:** lee `AGENTS.md` del repo y un `~/.config/opencode/AGENTS.md` global. Si una carpeta no tiene `AGENTS.md`, usa `CLAUDE.md`.

**Proteger `.env`:** por defecto OpenCode **pregunta** antes de leer `*.env` y `*.env.*`. Para denegarlo siempre, añade a `opencode.json` en la raíz del repo:

```jsonc
{
  "permissions": [
    { "action": "read", "resource": "*",              "effect": "allow" },
    { "action": "read", "resource": "*.env",          "effect": "deny" },  // .env
    { "action": "read", "resource": "*.env.*",        "effect": "deny" },  // .env.local, .env.production...
    { "action": "read", "resource": "*.env.example",  "effect": "allow" }  // la plantilla sí se puede leer
  ]
}
```

Gana la última regla que coincide: por eso `*.env.example` va al final, después de la regla que lo deniega junto al resto de `*.env.*`. Esta es la sintaxis de OpenCode v2; si el equipo usa la v1, la sintaxis es distinta (clave `permission`): consulta su página de permisos.

---

## 5. GitHub Copilot

### Copilot CLI

Documentación: <https://docs.github.com/en/copilot/how-tos/set-up/install-copilot-cli>

**Instalar:**

```sh
winget install GitHub.Copilot              # 🪟
brew install --cask copilot-cli            # 🍎 / 🐧
npm install -g @github/copilot             # cualquier sistema (Node.js 22 o superior)
```

**Iniciar sesión:** ejecuta `copilot` y escribe `/login`. Necesitas una licencia de Copilot, asignada por la organización o personal si está autorizada para el proyecto. **Si la cuenta es personal, es obligatorio** desactivar antes el uso de tus conversaciones y tu código para entrenar modelos (*opt-out*) en la configuración de privacidad de GitHub.

**Instrucciones:** lee `AGENTS.md`, `CLAUDE.md` y `.github/copilot-instructions.md`, y **combina todos los que encuentre**. Con la plantilla de la empresa, `CLAUDE.md` contiene `@AGENTS.md`, y Copilot también resuelve esa referencia, así que **recibe las reglas de `AGENTS.md` dos veces**. No hay conflicto funcional (son las mismas reglas), pero:

- **No copies las reglas a `CLAUDE.md` ni a `.github/copilot-instructions.md`.** Si alguna vez difieren de `AGENTS.md`, Copilot recibirá instrucciones contradictorias.
- **No borres `CLAUDE.md` para evitar la duplicación:** Claude Code lo necesita.

Los cambios en estos archivos no se aplican a una sesión ya abierta: ábrela de nuevo.

**Permisos:** se controlan con flags al lanzar `copilot`, con la forma `tipo(argumento)` (`shell`, `read`, `write`, `url`). Las reglas de denegar siempre ganan, incluso con `--allow-all`:

```sh
copilot --allow-tool='shell(git status)' --deny-tool='shell(git push)'
```

No uses `--allow-all` / `--yolo` en tu máquina de trabajo. Las aprobaciones que guardas quedan en `~/.copilot/permissions-config.json`.

**Proteger `.env` — limitación importante:** Copilot CLI **lee archivos sin pedir permiso** por defecto, y su documentación **no ofrece forma de denegar la lectura de un archivo concreto**: `read` solo se puede permitir o denegar entero. Por eso:

1. **Bloquea al menos la escritura** de los archivos de secretos (`write(...)` sí admite rutas):

   ```sh
   copilot --deny-tool='write(.env)'
   ```

2. **Da por hecho que Copilot puede leer tu `.env`.** En los repos donde lo uses, ese `.env` solo debe tener **valores de desarrollo local** (la BD de Docker, claves de prueba), nunca credenciales de producción ni tokens personales.
3. **Modo estricto**, si un repo maneja secretos que no pueden salir de la máquina: `copilot --deny-tool='read'` impide todas las lecturas de archivos. Es muy limitante, así que en esos repos es mejor usar un agente que sí bloquee rutas (Claude Code, Codex u OpenCode).
4. **Revisa cada comando de shell que te pida aprobar.** Un `shell(...)` puede leer cualquier archivo, así que denegar `cat .env` no es una protección real.

### Copilot en VS Code

Copilot Chat en modo agente también lee `AGENTS.md`. Abre la carpeta del worktree (no la del clon principal) en VS Code, para que trabaje sobre la rama correcta.

---

## 6. Comprobación final

- [ ] El agente abre dentro del repo con la cuenta autorizada para el proyecto.
- [ ] Si la cuenta es personal, el uso de datos para entrenamiento está desactivado.
- [ ] Al preguntarle "¿qué reglas obligatorias tiene este repo?", cita las de `AGENTS.md`.
- [ ] La lectura de `.env` está denegada (Claude Code, Codex, OpenCode). Con Codex, además, el proyecto es de confianza y `/status` muestra `Profile equipo`. Con Copilot CLI: la escritura está denegada y el `.env` solo tiene valores de desarrollo local.
- [ ] En Orca, un worktree de prueba arranca con tu agente y se elimina sin errores.
