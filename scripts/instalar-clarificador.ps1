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
    Fallar "no se pudo interpretar la versión de Claude Code; se necesita $versionMinima o superior."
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

# Lectura de archivos del usuario: si no se puede leer (bloqueado, sin permiso), se aborta sin haber escrito nada.
function Leer-Bytes($ruta) {
    try { return ,[IO.File]::ReadAllBytes($ruta) }
    catch { Fallar "no se puede leer '$ruta' (¿bloqueado o sin permiso?): $($_.Exception.Message)" }
}
function Texto-De([byte[]]$bytes) { if ($null -eq $bytes -or $bytes.Length -eq 0) { return '' }; return (New-Object System.Text.UTF8Encoding $false).GetString($bytes).TrimStart([char]0xFEFF) }

# ---- 5. gitignore global: se calcula ahora, se escribe después ----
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
$ignoreExiste = Test-Path -LiteralPath $excluye -PathType Leaf
$ignoreBytes = if ($ignoreExiste) { Leer-Bytes $excluye } else { [byte[]]@() }
$contenido = Texto-De $ignoreBytes
$presentes = $contenido -split "`r?`n"
$nuevas = @($lineasIgnore | Where-Object { $presentes -cnotcontains $_ })
$extraIgnore = ''
if ($nuevas.Count -gt 0) {
    $nl = if ($contenido.Contains("`r`n")) { "`r`n" } else { "`n" }
    if ($contenido.Length -gt 0 -and -not $contenido.EndsWith("`n")) { $extraIgnore = $nl }
    $extraIgnore += ($nuevas -join $nl) + $nl
}

# ---- 6. Atajo: se calcula ahora, se escribe después ----
$atajo = 'omitido (-SinAtajo)'
$extraPerfil = ''
$perfilExiste = $false
$perfilBytes = [byte[]]@()
if (-not $SinAtajo) {
    $perfilTexto = ''
    $perfilExiste = Test-Path -LiteralPath $Perfil -PathType Leaf
    if ($perfilExiste) {
        $perfilBytes = Leer-Bytes $Perfil
        $perfilTexto = Texto-De $perfilBytes
    }
    if ($perfilTexto -match '(?im)^\s*function\s+clar(\s|\{|$)') {
        $atajo = "ya existía en $Perfil"
    } else {
        $nl = if ($perfilTexto.Contains("`r`n")) { "`r`n" } else { "`n" }
        if ($perfilTexto.Length -gt 0 -and -not $perfilTexto.EndsWith("`n")) { $extraPerfil = $nl }
        $extraPerfil += '# Atajo del agente clarificador (instalar-clarificador.ps1)' + $nl
        $extraPerfil += 'function clar { claude --agent clarificador @args }' + $nl
        $atajo = "añadido a $Perfil"
    }
}

# ---- 7. Comprobaciones previas de escritura (todavía sin cambiar nada) ----
function Comprobar-Escritura($ruta) {
    if (-not (Test-Path -LiteralPath $ruta -PathType Leaf)) { return }
    try {
        $flujo = [IO.File]::Open($ruta, 'Open', 'ReadWrite', 'None')
        $flujo.Close()
    } catch {
        Fallar "no se puede escribir en '$ruta' (¿bloqueado, en uso o de solo lectura?)."
    }
}
Comprobar-Escritura $agente
Comprobar-Escritura $hook
if ($extraIgnore) { Comprobar-Escritura $excluye }
if ($extraPerfil) { Comprobar-Escritura $Perfil }

# ---- 8. Escritura con reversión: si algo falla, se deshace todo lo escrito ----
$deshacer = New-Object System.Collections.ArrayList
$script:noRevertido = @()

function Registrar($accion) { [void]$deshacer.Add($accion) }

function Deshacer-Todo {
    for ($i = $deshacer.Count - 1; $i -ge 0; $i--) {
        $a = $deshacer[$i]
        try {
            switch ($a.Tipo) {
                'borrar'    { if (Test-Path -LiteralPath $a.Ruta) { Remove-Item -LiteralPath $a.Ruta -Force } }
                'restaurar' { [IO.File]::WriteAllBytes($a.Ruta, $a.Bytes) }
                'carpeta'   { if (Test-Path -LiteralPath $a.Ruta) { [IO.Directory]::Delete($a.Ruta) } }
            }
        } catch { $script:noRevertido += $a.Ruta }
    }
}

function Asegurar-Carpeta($ruta) {
    $faltan = @()
    $p = $ruta
    while ($p -and -not (Test-Path -LiteralPath $p -PathType Container)) {
        $faltan = @($p) + $faltan
        $p = Split-Path -Parent $p
    }
    foreach ($f in $faltan) {
        [void][IO.Directory]::CreateDirectory($f)
        Registrar @{ Tipo = 'carpeta'; Ruta = $f }
    }
}

# Agente y hook: se escribe un temporal en la misma carpeta y se sustituye el destino de una vez.
function Escribir-Atomico($ruta, [byte[]]$bytes) {
    $tmp = "$ruta.tmp-" + [guid]::NewGuid().ToString('N')
    Registrar @{ Tipo = 'borrar'; Ruta = $tmp }
    [IO.File]::WriteAllBytes($tmp, $bytes)
    if (Test-Path -LiteralPath $ruta -PathType Leaf) {
        Registrar @{ Tipo = 'restaurar'; Ruta = $ruta; Bytes = [IO.File]::ReadAllBytes($ruta) }
    } else {
        Registrar @{ Tipo = 'borrar'; Ruta = $ruta }
    }
    Move-Item -LiteralPath $tmp -Destination $ruta -Force
}

# gitignore y perfil son del usuario: se añade en el sitio (sin sustituir el archivo) y se puede restaurar.
function Anexar-Texto($ruta, $existia, [byte[]]$original, [string]$extra) {
    if ($null -eq $original) { $original = [byte[]]@() }
    if ($existia) { Registrar @{ Tipo = 'restaurar'; Ruta = $ruta; Bytes = $original } }
    else { Registrar @{ Tipo = 'borrar'; Ruta = $ruta } }
    [IO.File]::AppendAllText($ruta, $extra, $utf8SinBom)
}

try {
    Asegurar-Carpeta (Split-Path -Parent $agente)
    Asegurar-Carpeta (Split-Path -Parent $hook)
    if ($extraIgnore) { Asegurar-Carpeta (Split-Path -Parent $excluye) }
    if ($extraPerfil) { Asegurar-Carpeta (Split-Path -Parent $Perfil) }

    foreach ($ruta in $existentes) {
        $copia = "$ruta.bak-" + (Get-Date -Format 'yyyyMMdd-HHmmss')
        $n = 1
        while (Test-Path -LiteralPath $copia) { $copia = "$ruta.bak-" + (Get-Date -Format 'yyyyMMdd-HHmmss') + "-$n"; $n++ }
        Registrar @{ Tipo = 'borrar'; Ruta = $copia }
        Copy-Item -LiteralPath $ruta -Destination $copia
        Write-Host "Copia de seguridad: $copia"
    }

    # Nunca Set-Content -Encoding UTF8: en Windows PowerShell 5.1 añade BOM y el archivo ya no empieza por '---'.
    Escribir-Atomico $agente ($utf8SinBom.GetBytes($texto))
    Escribir-Atomico $hook ([IO.File]::ReadAllBytes($plantillaHook))
    if ($extraIgnore) { Anexar-Texto $excluye $ignoreExiste $ignoreBytes $extraIgnore }
    if ($extraPerfil) { Anexar-Texto $Perfil $perfilExiste $perfilBytes $extraPerfil }
} catch {
    $motivo = $_.Exception.Message
    Deshacer-Todo
    Write-Host "Error al instalar: $motivo" -ForegroundColor Red
    if ($script:noRevertido.Count -gt 0) {
        Write-Host 'No se pudo revertir del todo. Revisa a mano:' -ForegroundColor Red
        $script:noRevertido | Select-Object -Unique | ForEach-Object { Write-Host "  $_" }
    } else {
        Write-Host 'Se ha revertido todo lo escrito; no ha cambiado nada.' -ForegroundColor Yellow
    }
    exit 1
}

# ---- 9. Avisos y resumen ----
if (-not $SinAtajo) {
    # Si el módulo de seguridad no carga, se omite la comprobación: es solo un aviso.
    try { $politica = Get-ExecutionPolicy } catch { $politica = $null }
    if ($politica -eq 'Restricted' -or $politica -eq 'AllSigned') {
        Write-Host "Aviso: la política de ejecución es $politica y el perfil no cargará, así que 'clar' no existirá. Usa 'claude --agent clarificador' o cambia la política tú mismo (no la he tocado)." -ForegroundColor Yellow
    }
    Write-Host 'Aviso: el perfil de Windows PowerShell 5.1 y el de PowerShell 7 son archivos distintos; el atajo solo se ha puesto en el indicado arriba. Para el otro, ejecuta el instalador desde esa consola.' -ForegroundColor Yellow
}
Write-Host ''
Write-Host 'Clarificador instalado:' -ForegroundColor Green
Write-Host "  Agente:           $agente"
Write-Host "  Hook:             $hook"
Write-Host "  Raíz de repos:    $Raiz"
Write-Host "  gitignore global: $excluye ($($lineasIgnore -join ', '))"
Write-Host "  Atajo 'clar':     $atajo"
Write-Host ''
Write-Host "Uso: abre una terminal nueva, entra en un repo bajo la raíz y escribe 'clar'."
