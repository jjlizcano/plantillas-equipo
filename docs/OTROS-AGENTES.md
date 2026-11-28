# Otros agentes: Codex, OpenCode y GitHub Copilot

Los flujos del [README](../README.md) funcionan con cualquier agente de IA. Las reglas (rama por tarea, worktrees, tests antes del commit, PR revisado por otra persona) son las mismas. Esta guía cubre lo que cambia por agente: **instalación, inicio de sesión, qué archivo de instrucciones lee y cómo proteger `.env`**.

Claude Code tiene su propia guía: [`INSTALACION-CLAUDE-CODE.md`](INSTALACION-CLAUDE-CODE.md).

> Estos CLIs cambian rápido. Si un comando de aquí falla, prevalece la documentación oficial enlazada en cada sección; actualiza esta guía en un PR.

---

## 1. Resumen

| | **Claude Code** | **Codex** (OpenAI) | **OpenCode** | **GitHub Copilot CLI** |
|---|---|---|---|---|
| Lee `AGENTS.md` | Vía `CLAUDE.md` con `@AGENTS.md` | ✅ | ✅ (si no hay, lee `CLAUDE.md`) | ✅ (también `CLAUDE.md` y `.github/copilot-instructions.md`) |
| Genera instrucciones con `/init` | ✅ (`CLAUDE.md`) | ✅ (`AGENTS.md`) | Ver su documentación | No documentado |
| Inicio de sesión | `claude` → navegador | `codex` → *Sign in with ChatGPT* | `/connect` dentro de la TUI | `/login` dentro de la sesión |
| Permisos | `.claude/settings.json` | `~/.codex/config.toml` | `opencode.json` | Flags `--allow-tool` / `--deny-tool` |

**Por qué funciona con todos:** la plantilla [`AGENTS-TEMPLATE.md`](../AGENTS-TEMPLATE.md) deja las reglas en `AGENTS.md`, que es el formato que leen Codex, OpenCode y Copilot. `CLAUDE.md` es solo una línea, `@AGENTS.md`, para Claude Code. No hace falta mantener un archivo de instrucciones por agente.

---

## 2. Reglas comunes, uses el agente que uses

1. **Las reglas del repo viven en `AGENTS.md`.** No crees `.github/copilot-instructions.md`, `GEMINI.md` ni otros archivos con reglas propias: se desincronizan. Si un agente necesita su archivo, que solo remita a `AGENTS.md`.
2. **Cuidado con `/init` en un repo que ya tiene `AGENTS.md`.** El `/init` de Codex (y el de otros agentes) **crea o reescribe `AGENTS.md`**. En un repo existente no lo ejecutes. Si lo haces, revisa el `git diff` y conserva todas las reglas obligatorias de la plantilla.
3. **Protege `.env` en la configuración del agente** y no solo en `AGENTS.md`: las instrucciones se pueden ignorar, los permisos no. Si el agente no permite bloquear archivos concretos, trabaja en modo con aprobación y no apruebes lecturas de `.env`.
4. **El agente nunca fusiona PRs** ni hace push sin que se lo pidas. Está en la plantilla, y vale para todos.
5. **En Orca,** elige el agente en **⚙️ (engranaje, abajo a la izquierda) → Configuración / Settings**, o al crear el worktree con `--agent <id>` (p. ej. `--agent codex`). Para los demás, usa el id que muestra Orca en su selector de agentes.

---

## 3. Codex (OpenAI)

Documentación: <https://developers.openai.com/codex/cli>

**Instalar:**

- 🐧🍎 y 🪟 con WSL:

  ```bash
  curl -fsSL https://chatgpt.com/codex/install.sh | sh
  ```

- 🪟 **Windows nativo:** Codex funciona en Windows sin WSL, con su propio sandbox. Usa el método de instalación para Windows de la documentación oficial.

**Iniciar sesión:** ejecuta `codex` dentro del repo y elige *Sign in with ChatGPT* con la cuenta de la empresa.

**Instrucciones:** lee `AGENTS.md` desde la raíz del repo hasta la carpeta actual, más un `~/.codex/AGENTS.md` global. **No lee `CLAUDE.md`**, así que en los repos de la empresa las reglas tienen que estar en `AGENTS.md` (como indica la plantilla).

**Permisos** (`~/.codex/config.toml`; también admite `.codex/config.toml` por proyecto si el proyecto es de confianza):

```toml
approval_policy = "on-request"     # pide aprobación cuando lo necesita
sandbox_mode    = "workspace-write" # solo escribe dentro del repo
```

No uses `sandbox_mode = "danger-full-access"` en tu máquina de trabajo. Codex permite además denegar rutas concretas, como `.env`, con *permission profiles*. Consulta la referencia de configuración oficial antes de copiar una sintaxis.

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

**Iniciar sesión:** abre `opencode` y usa `/connect` para conectar el proveedor de modelos de la empresa.

**Instrucciones:** lee `AGENTS.md` del repo y un `~/.config/opencode/AGENTS.md` global. Si una carpeta no tiene `AGENTS.md`, usa `CLAUDE.md`.

**Proteger `.env`:** por defecto OpenCode **pregunta** antes de leer `*.env` y `*.env.*`. Para denegarlo siempre, añade a `opencode.json` en la raíz del repo:

```jsonc
{
  "permissions": [
    { "action": "read", "resource": "*",     "effect": "allow" },
    { "action": "read", "resource": "*.env", "effect": "deny" }
  ]
}
```

Gana la última regla que coincide. Esta es la sintaxis de OpenCode v2; si el equipo usa la v1, la sintaxis es distinta (clave `permission`): consulta su página de permisos.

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

**Iniciar sesión:** ejecuta `copilot` y escribe `/login`. Necesitas una licencia de Copilot asignada por la organización.

**Instrucciones:** lee `AGENTS.md`, `CLAUDE.md` y `.github/copilot-instructions.md`, y combina los que encuentre. Con la plantilla de la empresa no hay conflicto: `CLAUDE.md` solo contiene `@AGENTS.md`. Los cambios en estos archivos no se aplican a una sesión ya abierta: ábrela de nuevo.

**Permisos:** se controlan con flags al lanzar `copilot`. Las reglas de denegar siempre ganan, incluso con `--allow-all`:

```sh
copilot --allow-tool='shell(git status)' --deny-tool='shell(git push)'
```

No uses `--allow-all` / `--yolo` en tu máquina de trabajo. Las aprobaciones que guardas quedan en `~/.copilot/permissions-config.json`.

### Copilot en VS Code

Copilot Chat en modo agente también lee `AGENTS.md`. Abre la carpeta del worktree (no la del clon principal) en VS Code, para que trabaje sobre la rama correcta.

---

## 6. Comprobación final

- [ ] El agente abre dentro del repo con la cuenta de la empresa.
- [ ] Al preguntarle "¿qué reglas obligatorias tiene este repo?", cita las de `AGENTS.md`.
- [ ] La lectura de `.env` está denegada o requiere tu aprobación.
- [ ] En Orca, un worktree de prueba arranca con tu agente y se elimina sin errores.
