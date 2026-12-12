# Guía del agente clarificador

Herramienta **opcional** y **solo para Windows**. El clarificador idea, cuestiona, diseña y redacta prompts; otros agentes implementan. No forma parte del flujo obligatorio del equipo: las reglas siguen en el `AGENTS.md` de cada repo.

## Qué es y cómo encaja

```
PENDIENTES <-> clarificador -> PLAN-AGENTES -> /orchestration de Orca -> ejecutores
```

1. Pruebas el producto y le cuentas lo que detectas. El clarificador lo convierte en requerimientos y los anota en `docs/PENDIENTES.md`.
2. Cuando decides qué hacer, redacta `docs/PLAN-AGENTES.md`: tareas por olas, dependencias, puertas y un prompt autocontenido por tarea.
3. Pasas ese plan a `/orchestration` de Orca, que lanza a los ejecutores.
4. Una persona revisa y fusiona cada PR. El clarificador nunca fusiona ni implementa.

El agente **no lee este repo de plantillas**. Las reglas de ingeniería (stack, Git, CI, requerimientos, autoría) las toma del `AGENTS.md` y de `docs/REQUERIMIENTOS.md` del repo en el que trabajes.

## Requisitos

- Windows y PowerShell (el instalador funciona en Windows PowerShell 5.1 y en PowerShell 7).
- `git` en el PATH.
- Claude Code **2.1.295 o superior** (`claude --version`).
- Este repo clonado (el instalador copia desde `templates/clarificador/`).

## Instalar

Desde el clon de este repo:

```powershell
.\scripts\instalar-clarificador.ps1 -Raiz <carpeta de tus repos>
```

`<carpeta de tus repos>` es la carpeta que **contiene** a tus repos, a cualquier profundidad (cada uno, con su `.git` en la raíz). No puede ser un repo: si la raíz es el propio repo, el hook bloquea la escritura. Si no la indicas, se usa la carpeta que contiene el clon de este repo. Debe existir y no puede llevar comillas dobles.

Qué hace, por este orden:

1. Valida sin cambiar nada: plantillas presentes, `git` y `claude` en el PATH y `claude` >= 2.1.295. Si la versión es anterior, aborta: sin `onFailure` el candado de escritura fallaría abierto.
2. Copia el agente a `~\.claude\agents\clarificador.md` y el hook a `~\.claude\hooks\solo-pendientes.ps1` (o bajo `CLAUDE_CONFIG_DIR`, si la tienes definida), con tu raíz y la ruta del hook ya sustituidas.
3. Añade `PENDIENTES.md` y `PLAN-AGENTES.md` al gitignore global, si faltan.
4. Añade al perfil de PowerShell la función `clar`, si no existe.

Si algo falla durante la escritura (archivo bloqueado, sin permisos), el instalador deshace todo lo que había escrito, también la instalación previa si usabas `-Force`, y sale con error. Antes de escribir comprueba que puede leer los archivos de usuario que va a tocar.

| Opción | Efecto |
|---|---|
| `-Raiz <ruta>` | Carpeta que contiene tus repos |
| `-Force` | Reinstala sobre una instalación existente, con copia de seguridad `.bak-AAAAMMDD-HHmmss` de agente y hook (cada `-Force` crea copias nuevas y no pisa las anteriores) |
| `-SinAtajo` | No toca el perfil de PowerShell |
| `-Perfil <ruta>` | Perfil donde poner `clar` (por defecto, `$PROFILE`) |

Agente y hook se tratan como una unidad: si alguno ya existe y no usas `-Force`, el instalador sale con error y no cambia nada.

Si Windows bloquea el script: `powershell -ExecutionPolicy Bypass -File .\scripts\instalar-clarificador.ps1 -Raiz <carpeta de tus repos>`.

## Abrir

```powershell
cd <repo>
clar                              # atajo, en una terminal nueva
claude --agent clarificador       # equivalente, sin atajo
```

Una sesión normal (`claude`) sigue igual y es la que usas para implementar. Cada sesión del clarificador empieza sin memoria de la anterior: para retomar algo, pídele un **prompt de relevo** con el estado y los pendientes.

## Actualizar

```powershell
git pull --ff-only
.\scripts\instalar-clarificador.ps1 -Raiz <carpeta de tus repos> -Force
```

No hay nada que recuperar: el agente no se edita, se reinstala desde la plantilla. Las copias `.bak-*` quedan junto a los archivos por si las necesitas.

## Desinstalar (a mano)

1. Borra `clarificador.md` de la carpeta `agents` y `solo-pendientes.ps1` de la carpeta `hooks`, dentro de `~\.claude` (o de `CLAUDE_CONFIG_DIR`). Borra también los `.bak-*`, si los hay.
2. Quita de tu perfil de PowerShell el comentario y la línea `function clar { ... }`.
3. Si quieres, quita `PENDIENTES.md` y `PLAN-AGENTES.md` del gitignore global (el de `git config --global --get core.excludesFile`, o `~\.config\git\ignore` si no está definido).

## Qué puede y qué no

| Puede | No puede |
|---|---|
| Leer y buscar en archivos que tu usuario de Windows pueda leer, y consultar la web (WebSearch y WebFetch) | Usar la terminal (`git`, tests, `gh`) |
| Buscar y leer en la web | Lanzar otros agentes |
| Hacerte preguntas | Escribir cualquier archivo que no sea uno de los dos de abajo |
| Escribir **solo** `docs/PENDIENTES.md` y `docs/PLAN-AGENTES.md` de un repo bajo tu raíz (el segundo pide tu confirmación en cada escritura) | |

Un hook de escritura es el candado: bloquea cualquier `Edit`/`Write` que no cumpla **todas** estas condiciones.

- El archivo se llama exactamente `PENDIENTES.md` o `PLAN-AGENTES.md` (distingue mayúsculas).
- Está en la carpeta `docs/` de un repo cuya raíz está bajo la carpeta indicada con `-Raiz`.
- Esa raíz contiene un directorio `.git`.
- Git ignora ese archivo (por eso el instalador toca el gitignore global).
- Ninguna carpeta entre la raíz y el archivo es un enlace (junction o enlace simbólico); si lo fuera, la escritura podría salir del repo.

Si necesitas el historial del repo, el agente te pedirá que lo ejecutes tú: `! git log --oneline -10` deja la salida en la conversación.

## Los dos archivos

| Archivo | Para qué | Quién lo mantiene |
|---|---|---|
| `docs/PENDIENTES.md` | Lo que detectas probando el producto: problema, qué quieres, criterios verificables, prioridad y estado | Tú y el clarificador |
| `docs/PLAN-AGENTES.md` | Instrucción para `/orchestration` de Orca: tareas, olas, puertas y un prompt por tarea | El clarificador; se reemplaza al terminar el plan |

- **Caducan:** reflejan el estado del repo en una fecha y un commit concretos (van en la cabecera). Antes de apoyarte en ellos, compara con el estado actual. La fuente de verdad es `AGENTS.md` y `docs/REQUERIMIENTOS.md`.
- **No se versionan:** el gitignore global los oculta en todos tus repos. Si cambias de PC, no viajan con el repo.

## Limitaciones

- **Solo Windows.** El hook es un script de PowerShell y el instalador asume rutas con letra de unidad.
- **No escribe desde worktrees.** El hook exige un directorio `.git` en la raíz del repo; en un worktree de Orca `.git` es un archivo. Abre el clarificador en el clon principal del repo.
- **El gitignore global oculta cualquier `PENDIENTES.md` o `PLAN-AGENTES.md`** en todos tus repos, también los que sí quisieras versionar.
- **Puede leer cualquier archivo que tu usuario de Windows pueda leer**, no solo los del repo (por ejemplo, claves en tu carpeta de usuario), y tiene acceso a la web (WebSearch y WebFetch).
- **Un texto malicioso en una página o en un archivo podría intentar que el agente envíe datos privados a internet.** No abras el clarificador sobre contenido no confiable ni en carpetas con secretos.
- Las reglas `deny` del `settings.json` del proyecto sí aplican a esta sesión (comprobado: un `deny` sobre `.env` bloqueó su lectura). Mantenlas al día: son la barrera frente a los secretos del repo. No cubren la lectura fuera del repo ni el acceso a la web.
- Los cambios en el agente se aplican al abrir una sesión nueva.

## Si algo falla

| Síntoma | Qué revisar |
|---|---|
| El instalador dice `el clarificador ya está instalado` | Es lo esperado sin `-Force`; no ha cambiado nada. Para reinstalar, añade `-Force` |
| `Claude Code X es anterior a 2.1.295` | Actualiza Claude Code; el instalador no ha cambiado nada |
| `no se encuentra 'git'` o `'claude'` en el PATH | Instálalo o abre una terminal nueva y comprueba `git --version` y `claude --version` |
| `no se pudo interpretar la versión` | El instalador aborta sin cambiar nada. Comprueba que `claude --version` funciona y da 2.1.295 o más |
| `no se puede leer` o `no se puede escribir` | Un archivo del instalador está bloqueado o sin permiso; ciérralo y repite. No se ha cambiado nada |
| `Bloqueado: ... es un enlace` | Un repo, `docs` o una carpeta entre la raíz y el archivo es un junction o enlace simbólico; usa la ruta real como raíz |
| `claude --agent clarificador` no encuentra el agente | Que `clarificador.md` esté en la carpeta `agents` de `~\.claude` (o de `CLAUDE_CONFIG_DIR`) y empiece por `---` con `name: clarificador` |
| `clar` no se reconoce | Abre una terminal nueva. Comprueba que el perfil contiene `function clar`. El perfil de Windows PowerShell 5.1 y el de PowerShell 7 son archivos distintos: instala desde la consola que usas, o ejecuta `claude --agent clarificador` |
| `clar` sigue sin existir y la política de ejecución es `Restricted` o `AllSigned` | El perfil no carga con esa política; el instalador no la cambia |
| Un `Write` falla con `Bloqueado: ...` | Lee el motivo: nombre distinto, fuera de `docs/`, repo fuera de tu raíz, sin directorio `.git` (por ejemplo, un worktree) o archivo no ignorado por Git |
| `Git no ignora 'docs/...'` | Comprueba que las dos líneas están en el gitignore global y que `git check-ignore -v docs/PENDIENTES.md` lo confirma dentro del repo |
| Dice que no puede escribir y te da el texto | Es lo esperado cuando el hook bloquea: pega el texto tú |
