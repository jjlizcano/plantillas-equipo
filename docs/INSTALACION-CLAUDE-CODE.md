# Instalación de Claude Code

Guía directa para dejar Claude Code listo en tu máquina: instalar, iniciar sesión, configurar permisos básicos y preparar el `AGENTS.md`/`CLAUDE.md` de un repositorio con `/init`.

> Es la fase 0 y la fase 6 del [plan de instalación completo](PLAN-INSTALACION-EQUIPO.md). Si vas a preparar toda la máquina, sigue ese plan; esta guía sirve sola cuando solo necesitas Claude Code.

---

## 1. Requisitos

| Sistema | Requisito previo |
|---|---|
| 🪟 Windows 10/11 | **Git for Windows** (Claude Code lo usa como shell): `winget install --id Git.Git -e` |
| 🐧 Linux (Ubuntu/Debian) | `curl` y `git`: `sudo apt update && sudo apt install -y curl git` |
| 🍎 macOS | Herramientas de línea de comandos: `xcode-select --install` |

Además, una **cuenta de Claude de la empresa** (plan Pro/Max/Team/Enterprise) o una clave de la Anthropic Console asignada por el equipo.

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

La primera vez abre el navegador para iniciar sesión. Elige la **cuenta de la empresa**, no una personal. Dentro de la sesión:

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

**Reglas del equipo.** Cada repositorio puede versionar sus permisos en `.claude/settings.json`. Como mínimo, bloquea la lectura de secretos y permite los comandos seguros de siempre:

```json
{
  "permissions": {
    "allow": [
      "Bash(uv run pytest:*)",
      "Bash(git status:*)",
      "Bash(git diff:*)",
      "Bash(git log:*)"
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

## 6. Comprobación final

- [ ] `claude --version` responde y `claude doctor` no muestra errores.
- [ ] `/status` muestra la cuenta de la empresa.
- [ ] El repo tiene `AGENTS.md` (y `CLAUDE.md` con `@AGENTS.md`) basado en la plantilla.
- [ ] `.claude/settings.json` bloquea `Read(./.env)`.

Siguiente paso: si vas a trabajar en varias tareas a la vez, instala Orca con [`INSTALACION-ORCA.md`](INSTALACION-ORCA.md). Los flujos de trabajo están en el [README](../README.md).
