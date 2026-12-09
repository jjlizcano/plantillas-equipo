# Convierte un repositorio recién creado desde plantillas-equipo en un proyecto limpio.
# Uso: .\scripts\init-proyecto.ps1 [-Force]
[CmdletBinding()]
param([switch]$Force)

$ErrorActionPreference = 'Stop'
$raiz = Split-Path -Parent $PSScriptRoot
Set-Location -LiteralPath $raiz

foreach ($ruta in 'AGENTS-TEMPLATE.md', 'templates/ci.yml', 'templates/.gitignore') {
    if (-not (Test-Path -LiteralPath $ruta -PathType Leaf)) {
        Write-Host "Error: falta $ruta. ¿El proyecto ya está inicializado? No se ha cambiado nada." -ForegroundColor Red
        exit 1
    }
}

# Git escribe en stderr cuando no hay repositorio; en PowerShell 5.1 eso no debe abortar el script.
$ErrorActionPreference = 'Continue'
$origen = git config --get remote.origin.url 2>$null
$null = git rev-parse --is-inside-work-tree 2>$null
$hayRepo = $LASTEXITCODE -eq 0
$ErrorActionPreference = 'Stop'

# Protección: no vaciar por error el propio repositorio de plantillas.
if (-not $Force -and "$origen" -match '[/:]plantillas-equipo(\.git)?/?$') {
    Write-Host "Error: 'origin' apunta al repositorio de plantillas ($origen). No se ha cambiado nada." -ForegroundColor Red
    Write-Host "Crea tu proyecto con 'Use this template', o quita ese remoto (git remote remove origin)."
    Write-Host "Para continuar de todos modos, añade -Force."
    exit 1
}

if (-not (Test-Path -LiteralPath 'AGENTS.md')) { Copy-Item -LiteralPath 'AGENTS-TEMPLATE.md' -Destination 'AGENTS.md' }
$null = New-Item -ItemType Directory -Force -Path '.github/workflows'
Copy-Item -LiteralPath 'templates/ci.yml' -Destination '.github/workflows/ci.yml' -Force
Copy-Item -LiteralPath 'templates/.gitignore' -Destination '.gitignore' -Force
if (-not (Test-Path -LiteralPath 'CLAUDE.md')) { Set-Content -LiteralPath 'CLAUDE.md' -Value '@AGENTS.md' -Encoding Ascii }

$sobrantes = 'docs', 'proyectos', 'postgres', 'templates', 'scripts', 'AGENTS-TEMPLATE.md', 'README.md'
if ($hayRepo) {
    git rm -rfq --ignore-unmatch -- $sobrantes
    if ($LASTEXITCODE -ne 0) { Write-Host 'Error: git rm ha fallado.' -ForegroundColor Red; exit 1 }
    git -c core.safecrlf=false add -- .gitignore AGENTS.md CLAUDE.md .github/workflows/ci.yml
    if ($LASTEXITCODE -ne 0) { Write-Host 'Error: git add ha fallado.' -ForegroundColor Red; exit 1 }
}
# Lo que no estuviera rastreado por Git (o todo, si no hay repositorio).
foreach ($ruta in $sobrantes) {
    if (-not (Test-Path -LiteralPath $ruta)) { continue }
    # Windows no deja borrar una carpeta en la que haya una terminal abierta.
    try { Remove-Item -LiteralPath $ruta -Recurse -Force }
    catch { Write-Warning "No se pudo borrar '$ruta' (¿hay una terminal o un programa usándola?). Bórrala a mano." }
}

Write-Host @'

Proyecto inicializado. Se conservan:
  .claude/                   configuración de Claude Code del equipo
  AGENTS.md                  reglas para los agentes
  CLAUDE.md                  apunta a AGENTS.md
  .github/workflows/ci.yml   CI con uv + pytest
  .gitignore                 para Python / FastAPI / uv

Antes del commit inicial:
  1. Completa los <placeholders> de AGENTS.md y borra su comentario inicial.
  2. Crea docs/REQUERIMIENTOS.md (formato en AGENTS.md).
  3. Prepara y revisa los cambios: git add -A, git status  y  git diff --staged
'@
