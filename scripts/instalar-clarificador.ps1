# Instala el agente "clarificador" (solo Windows) en tu perfil de Claude Code.
# Uso: .\scripts\instalar-clarificador.ps1 [-Raiz <carpeta de tus repos>] [-Force] [-SinAtajo] [-Perfil <ruta>]
[CmdletBinding()]
param(
    [string]$Raiz,
    [switch]$Force,
    [switch]$SinAtajo,
    [string]$Perfil = [string]$PROFILE
)

$ErrorActionPreference = 'Stop'
$versionMinima = [version]'2.1.295'
$lineasIgnore = 'PENDIENTES.md', 'PLAN-AGENTES.md'
$utf8SinBom = New-Object System.Text.UTF8Encoding $false

function Fallar($mensaje) {
    Write-Host "Error: $mensaje No se ha cambiado nada." -ForegroundColor Red
    exit 1
}

# ---- 1. Validaciones (sin cambiar nada) ----
$plantillas = Join-Path (Split-Path -Parent $PSScriptRoot) 'templates\clarificador'
$plantillaAgente = Join-Path $plantillas 'clarificador.md'
$plantillaHook = Join-Path $plantillas 'solo-pendientes.ps1'
foreach ($ruta in $plantillaAgente, $plantillaHook) {
    if (-not (Test-Path -LiteralPath $ruta -PathType Leaf)) { Fallar "falta la plantilla $ruta." }
}

foreach ($herramienta in 'git', 'claude') {
    if (-not (Get-Command $herramienta -ErrorAction SilentlyContinue)) {
        Fallar "no se encuentra '$herramienta' en el PATH."
    }
}

# Git y claude escriben en stderr; en PowerShell 5.1 eso no debe abortar el script.
$ErrorActionPreference = 'Continue'
$salidaVersion = (& claude --version 2>&1 | Out-String)
$ErrorActionPreference = 'Stop'
if ($salidaVersion -match '(\d+)\.(\d+)\.(\d+)') {
    $versionClaude = [version]"$($Matches[1]).$($Matches[2]).$($Matches[3])"
    if ($versionClaude -lt $versionMinima) {
        Fallar "Claude Code $versionClaude es anterior a $versionMinima; sin 'onFailure' el candado del hook fallaría abierto. Actualiza Claude Code."
    }
} else {
    Write-Host "Aviso: no se pudo interpretar la versión de Claude Code; se necesita $versionMinima o superior. Se continúa." -ForegroundColor Yellow
}

if ([string]::IsNullOrWhiteSpace($Raiz)) { $Raiz = Split-Path -Parent (Split-Path -Parent $PSScriptRoot) }
if (-not (Test-Path -LiteralPath $Raiz -PathType Container)) { Fallar "la raíz '$Raiz' no existe." }
$Raiz = [IO.Path]::GetFullPath($Raiz).TrimEnd('\', '/')
if ($Raiz.Length -eq 2) { $Raiz += '\' }
if ($Raiz -notmatch '^[A-Za-z]:[\\/]') { Fallar "la raíz '$Raiz' debe ser una ruta con letra de unidad (por ejemplo C:\Repos)." }
if ($Raiz.Contains('"')) { Fallar 'la raíz no puede contener comillas dobles.' }

# ---- 2. Destino ----
if ($env:CLAUDE_CONFIG_DIR) { $destino = [IO.Path]::GetFullPath($env:CLAUDE_CONFIG_DIR) }
else { $destino = Join-Path $HOME '.claude' }
$agente = Join-Path $destino 'agents\clarificador.md'
$hook = Join-Path $destino 'hooks\solo-pendientes.ps1'
if ($hook.Contains('"')) { Fallar 'la ruta del hook no puede contener comillas dobles.' }

# ---- 3. Agente y hook son una unidad ----
$existentes = @($agente, $hook | Where-Object { Test-Path -LiteralPath $_ })
if ($existentes.Count -gt 0 -and -not $Force) {
    Write-Host 'Error: el clarificador ya está instalado:' -ForegroundColor Red
    $existentes | ForEach-Object { Write-Host "  $_" }
    Write-Host 'No se ha cambiado nada. Para actualizarlo (con copia de seguridad .bak-AAAAMMDD-HHmmss): .\scripts\instalar-clarificador.ps1 -Force'
    exit 1
}

# ---- 4. Texto del agente ----
$raizYaml = $Raiz.Replace('\', '/')
$hookYaml = $hook.Replace('\', '/')
$texto = [IO.File]::ReadAllText($plantillaAgente, [Text.Encoding]::UTF8)
$texto = $texto.Replace("`r", '').Replace('{{RAIZ}}', $raizYaml).Replace('{{HOOK}}', $hookYaml)
if ($texto.Contains('{{')) { Fallar 'quedaron marcadores {{...}} sin sustituir en la plantilla.' }

# A partir de aquí se escribe.
foreach ($carpeta in (Split-Path -Parent $agente), (Split-Path -Parent $hook)) {
    New-Item -ItemType Directory -Force -Path $carpeta | Out-Null
}
if ($existentes.Count -gt 0) {
    foreach ($ruta in $existentes) {
        $copia = "$ruta.bak-" + (Get-Date -Format 'yyyyMMdd-HHmmss')
        $n = 1
        while (Test-Path -LiteralPath $copia) { $copia = "$ruta.bak-" + (Get-Date -Format 'yyyyMMdd-HHmmss') + "-$n"; $n++ }
        Copy-Item -LiteralPath $ruta -Destination $copia -Force
        Write-Host "Copia de seguridad: $copia"
    }
}
# Nunca Set-Content -Encoding UTF8: en Windows PowerShell 5.1 anade BOM y el archivo ya no empieza por '---'.
[IO.File]::WriteAllText($agente, $texto, $utf8SinBom)

# ---- 5. Hook ----
Copy-Item -LiteralPath $plantillaHook -Destination $hook -Force

# ---- 6. gitignore global ----
$ErrorActionPreference = 'Continue'
$excluye = (& git config --global --get core.excludesFile 2>$null | Out-String).Trim()
$ErrorActionPreference = 'Stop'
if ($excluye) {
    if ($excluye -eq '~') { $excluye = $HOME }
    elseif ($excluye -match '^~[\\/]') { $excluye = Join-Path $HOME $excluye.Substring(2) }
} else {
    $base = if ($env:XDG_CONFIG_HOME) { $env:XDG_CONFIG_HOME } else { Join-Path $HOME '.config' }
    $excluye = Join-Path $base 'git\ignore'
}
$excluye = [IO.Path]::GetFullPath($excluye)
New-Item -ItemType Directory -Force -Path (Split-Path -Parent $excluye) | Out-Null
$contenido = ''
if (Test-Path -LiteralPath $excluye -PathType Leaf) { $contenido = [IO.File]::ReadAllText($excluye) }
$presentes = $contenido -split "`r?`n"
$nuevas = @($lineasIgnore | Where-Object { $presentes -cnotcontains $_ })
if ($nuevas.Count -gt 0) {
    $nl = if ($contenido.Contains("`r`n")) { "`r`n" } else { "`n" }
    $extra = ''
    if ($contenido.Length -gt 0 -and -not $contenido.EndsWith("`n")) { $extra = $nl }
    $extra += ($nuevas -join $nl) + $nl
    [IO.File]::AppendAllText($excluye, $extra, $utf8SinBom)
}

# ---- 7. Atajo ----
$atajo = 'omitido (-SinAtajo)'
if (-not $SinAtajo) {
    $perfilTexto = ''
    if (Test-Path -LiteralPath $Perfil -PathType Leaf) { $perfilTexto = [IO.File]::ReadAllText($Perfil) }
    if ($perfilTexto -match '(?im)^\s*function\s+clar(\s|\{|$)') {
        $atajo = "ya existía en $Perfil"
    } else {
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent $Perfil) | Out-Null
        $nl = if ($perfilTexto.Contains("`r`n")) { "`r`n" } else { "`n" }
        $extra = ''
        if ($perfilTexto.Length -gt 0 -and -not $perfilTexto.EndsWith("`n")) { $extra = $nl }
        $extra += '# Atajo del agente clarificador (instalar-clarificador.ps1)' + $nl
        $extra += 'function clar { claude --agent clarificador @args }' + $nl
        [IO.File]::AppendAllText($Perfil, $extra, $utf8SinBom)
        $atajo = "añadido a $Perfil"
    }
    # Si el módulo de seguridad no carga, se omite la comprobación: es solo un aviso.
    try { $politica = Get-ExecutionPolicy } catch { $politica = $null }
    if ($politica -eq 'Restricted' -or $politica -eq 'AllSigned') {
        Write-Host "Aviso: la política de ejecución es $politica y el perfil no cargará, así que 'clar' no existirá. Usa 'claude --agent clarificador' o cambia la política tú mismo (no la he tocado)." -ForegroundColor Yellow
    }
    Write-Host 'Aviso: el perfil de Windows PowerShell 5.1 y el de PowerShell 7 son archivos distintos; el atajo solo se ha puesto en el indicado arriba. Para el otro, ejecuta el instalador desde esa consola.' -ForegroundColor Yellow
}

# ---- 8. Resumen ----
Write-Host ''
Write-Host 'Clarificador instalado:' -ForegroundColor Green
Write-Host "  Agente:           $agente"
Write-Host "  Hook:             $hook"
Write-Host "  Raíz de repos:    $Raiz"
Write-Host "  gitignore global: $excluye ($($lineasIgnore -join ', '))"
Write-Host "  Atajo 'clar':     $atajo"
Write-Host ''
Write-Host "Uso: abre una terminal nueva, entra en un repo bajo la raíz y escribe 'clar'."
