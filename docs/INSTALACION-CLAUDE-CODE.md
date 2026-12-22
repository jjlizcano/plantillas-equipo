# Instalación de Claude Code

Guía directa para dejar Claude Code listo en tu máquina: instalar, iniciar sesión, configurar permisos básicos y los modelos, y preparar el `AGENTS.md`/`CLAUDE.md` de un repositorio con `/init`.

> Es la fase 0 y la fase 6 del [plan de instalación completo](PLAN-INSTALACION-EQUIPO.md). Si vas a preparar toda la máquina, sigue ese plan; esta guía sirve sola cuando solo necesitas Claude Code.

---

## 1. Requisitos

| Sistema | Requisito previo |
|---|---|
| 🪟 Windows 10/11 | **Git for Windows** (Claude Code lo usa como shell): `winget install --id Git.Git -e` |
| 🐧 Linux (Ubuntu/Debian) | `curl` y `git`: `sudo apt update && sudo apt install -y curl git` |
| 🍎 macOS | Herramientas de línea de comandos: `xcode-select --install` |

Además, una **cuenta de Claude autorizada para el proyecto**, de la empresa o personal (plan Pro/Max/Team/Enterprise), o una clave de la Anthropic Console. **Si la cuenta es personal, es obligatorio** desactivar antes el uso de tus conversaciones y tu código para entrenar modelos (*opt-out*) en la configuración de privacidad de Anthropic.

## 2. Instalar

Usa el **instalador nativo**. Se actualiza solo y no depende de Node.js. Abre la terminal **sin** permisos de administrador.

🪟 Windows (PowerShell):

```powershell
irm https://claude.ai/install.ps1 | iex
```

🐧 Linux y 🍎 macOS:

```bash
curl -fsSL https://claude.ai/install.sh | bash
```

Cierra la terminal y abre otra nueva. **Verificar:**

```sh
claude --version
claude doctor        # diagnóstico: tipo de instalación, PATH, actualizaciones
```

Si `claude` no se reconoce, la terminal se abrió antes de instalar: ábrela de nuevo. No edites el PATH a mano sin revisar antes `claude doctor`.

## 3. Iniciar sesión

```sh
cd <carpeta de un repositorio>
claude
```

La primera vez abre el navegador para iniciar sesión. Elige la **cuenta autorizada para el proyecto**, de la empresa o personal. Dentro de la sesión:

- `/login` cambia de cuenta y `/logout` cierra la sesión.
- `/status` muestra con qué cuenta y modelo estás trabajando.

## 4. Permisos básicos

Claude Code pide aprobación antes de editar archivos o ejecutar comandos. **Lee siempre lo que apruebas.**

**Modos** (se alternan con `Shift+Tab` dentro de la sesión):

| Modo | Cuándo usarlo |
|---|---|
| Normal (por defecto) | Pide permiso para cada edición y comando. Úsalo mientras te familiarizas |
| Aceptar ediciones | Edita sin preguntar, pero sigue pidiendo permiso para los comandos |
| Plan | Solo lee y propone un plan, sin tocar nada. Úsalo antes de tareas grandes |

**Reglas del equipo.** Cada repositorio versiona sus permisos en `.claude/settings.json`. La configuración recomendada completa (estos permisos más la [configuración de modelos](#6-modelos-opus--haiku)) está en [`.claude/settings.json`](../.claude/settings.json) del repo de plantillas: cópiala a la raíz de cada repo. Como mínimo, bloquea la lectura de secretos y permite los comandos seguros de siempre:

```json
{
  "permissions": {
    "allow": [
      "Bash(uv run pytest *)",
      "Bash(git status *)",
      "Bash(git diff *)",
      "Bash(git log *)"
    ],
    "deny": [
      "Read(./.env)",
      "Read(./.env.*)"
    ]
  }
}
```

- **`.claude/settings.json`** se commitea: son las reglas comunes del repo.
- **`.claude/settings.local.json`** es personal y **no** se commitea (añádelo a `.gitignore`).
- **`~/.claude/settings.json`** aplica a todos tus proyectos.
- Para revisar o editar las reglas desde la sesión: `/permissions`.

No uses `--dangerously-skip-permissions` en tu máquina de trabajo.

## 5. Preparar el repositorio con `/init`

`AGENTS.md`/`CLAUDE.md` es el contrato entre el repo y el agente: comandos, estructura y reglas. Se lee al empezar cada sesión.

1. Dentro del repo, abre `claude` y ejecuta:

   ```text
   /init
   ```

   Claude analiza el código y genera un `CLAUDE.md` con los comandos y la arquitectura que detecta.

2. Fusiona el resultado con la [plantilla de la empresa](../AGENTS-TEMPLATE.md): las **reglas obligatorias** salen de la plantilla, y los comandos y la arquitectura, de lo que generó `/init`. Puedes pedírselo al propio Claude:

   ```text
   Fusiona el CLAUDE.md que acabas de generar con la plantilla <ruta>/AGENTS-TEMPLATE.md:
   conserva todas las reglas obligatorias de la plantilla, rellena sus placeholders con lo
   que detectaste y guarda el resultado como AGENTS.md. Deja CLAUDE.md con una sola línea: @AGENTS.md
   ```

3. Revisa el resultado, súbelo en una rama y ábrelo como PR, como cualquier otro cambio.

## 6. Modelos (Opus + Haiku)

Configuración recomendada del equipo para repartir el trabajo entre modelos:

| Papel | Modelo | Qué hace |
|---|---|---|
| Principal | **Opus** | Lee, edita y ejecuta: hace el trabajo de la sesión |
| Subagentes | **Haiku** por defecto | Tareas delegadas (agentes propios, compañeros de equipo). Los que definen su propio `model` lo conservan. Excepción: los integrados `Explore` y `Plan` usan el modelo principal (aquí, Opus) |

La regla de cuándo presentar un plan y esperar la aprobación de una persona (arquitectura, migraciones de BD, cambios complejos en varios archivos) está en la sección "Planificación" de [`AGENTS-TEMPLATE.md`](../AGENTS-TEMPLATE.md).

### 6.1 Requisitos

1. **Actualiza Claude Code:**

   ```sh
   claude update
   claude --version
   ```

### 6.2 Configuración

**En cada repo (recomendado):** copia [`.claude/settings.json`](../.claude/settings.json) del repo de plantillas a la raíz del repo y commitéalo. Así todo el equipo trabaja igual en ese proyecto. `.claude/settings.json` **no** debe estar en `.gitignore`; solo `.claude/settings.local.json`.

**Para todos tus proyectos:** añade este bloque a tu `~/.claude/settings.json` global (🪟 `%USERPROFILE%\.claude\settings.json`). Si el archivo ya existe, fusiona las claves en lugar de sustituirlo:

```json
{
  "model": "opus",
  "env": {
    "CLAUDE_CODE_SUBAGENT_MODEL": "haiku"
  }
}
```

- **`model`:** el modelo principal de la sesión.
- **`CLAUDE_CODE_SUBAGENT_MODEL`:** el modelo de los subagentes que no tienen otro asignado. Un subagente puede fijar otro con `model:` en su archivo (p. ej. `model: opus` para uno que revisa PR). Excepción: sin `CLAUDE_CODE_SUBAGENT_MODEL_FORCE`, esta variable no cambia el modelo de los subagentes integrados `Explore` y `Plan`: usan el de la conversación principal, aquí Opus. Fuente: [documentación de subagentes](https://code.claude.com/docs/en/sub-agents).

La configuración del repo (`.claude/settings.json`) prevalece sobre la global. Los cambios en `env` se aplican al abrir una sesión nueva.

### 6.3 Verificar que funciona

Abre una sesión nueva con `claude` dentro del repo y comprueba:

| Comando | Qué debe mostrar |
|---|---|
| `/model` | Opus como modelo activo |
| `/usage` | El consumo de la sesión |

### 6.4 Revertir

Hay dos formas de cambiar el modelo principal durante una sesión:

- **Solo esta sesión:** abre `/model` y pulsa `s` sobre el modelo elegido.
- **Además, como predeterminado del usuario:** `/model sonnet` guarda la elección como tu modelo por defecto.

```text
/model sonnet     # cambia el modelo principal y lo deja como predeterminado del usuario
```

Si el repo fija `model` en su `.claude/settings.json`, ese valor vuelve a aplicarse en cada sesión nueva. Fuente: [configuración de modelos](https://code.claude.com/docs/en/model-config).

Para revertirlo del todo, quita `model` y la variable de `env` de `~/.claude/settings.json` y, si el repo los versiona, de su `.claude/settings.json` (en una rama y un PR).

**Si copiaste la configuración anterior** (Modo Advisor): quita `advisorModel` y `CLAUDE_CODE_SUBAGENT_MODEL_FORCE`, y pon `"model": "opus"` en tu `~/.claude/settings.json` y en los repos donde la copiaste.

## 7. Comprobación final

- [ ] `claude --version` responde y `claude doctor` no muestra errores.
- [ ] `/status` muestra la cuenta autorizada para el proyecto.
- [ ] Si la cuenta es personal, el uso de datos para entrenamiento está desactivado.
- [ ] El repo tiene `AGENTS.md` (y `CLAUDE.md` con `@AGENTS.md`) basado en la plantilla.
- [ ] `.claude/settings.json` bloquea `Read(./.env)`.
- [ ] `/model` muestra Opus.

Siguiente paso: si vas a trabajar en varias tareas a la vez, instala Orca con [`INSTALACION-ORCA.md`](INSTALACION-ORCA.md). Los flujos de trabajo están en el [README](../README.md).
