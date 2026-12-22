
# Lee un log de partida de VODKA y devuelve sus numeros (o $null si no hay nada). Solo cuenta desde que se juega.
function Analizar-Log([string]$ruta) {
    if (-not (Test-Path -LiteralPath $ruta)) { return $null }
    $esc = [char]27
    $reT = [regex]'(\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d)(?:\.\d+)?Z'
    $primero = $null; $ultimo = $null; $cap = $null; $enJuego = $false; $generador = $null
    $fps = New-Object System.Collections.Generic.List[double]
    $p95 = New-Object System.Collections.Generic.List[double]
    $tirones = 0; $gordos = 0; $peor = 0; $errores = 0
    $fs = New-Object System.IO.FileStream($ruta, [System.IO.FileMode]::Open, [System.IO.FileAccess]::Read, [System.IO.FileShare]::ReadWrite)
    $sr = New-Object System.IO.StreamReader($fs)
    try {
        while ($null -ne ($raw = $sr.ReadLine())) {
            $l = $raw -replace "$esc\[[0-9;]*m", ''
            $m = $reT.Match($l)
            if ($m.Success) {
                if (-not $primero) { $primero = $m.Groups[1].Value }
                $ultimo = $m.Groups[1].Value
            }
            if (-not $cap -and $l -match 'frame_rate=(\d+) \(LARP_FRAME_RATE\)') { $cap = [int]$Matches[1] }
            if ($l -match '(DLSS|FSR) frame generation: (?:on|feature made|context made)') { $generador = $Matches[1] }
            if ($l.Contains(' ERROR ')) { $errores++ }
            if ($l -match 'larp_gpu::host: ([\d.]+) fps, .*?(\d+) draws/frame') {
                if ([int]$Matches[2] -gt 1000) { $enJuego = $true; $fps.Add([double]::Parse($Matches[1], $inv)) }
            } elseif ($enJuego -and $l -match 'times between presents over \d+ frames: .*?95th percentile ([\d.]+)') {
                $p95.Add([double]::Parse($Matches[1], $inv))
            } elseif ($enJuego -and $l -match 'hitch: frame interval exceeded threshold dt_ms=([\d.]+)') {
                $ms = [double]::Parse($Matches[1], $inv)
                $tirones++
                if ($ms -ge 300) { $gordos++ }
                if ($ms -gt $peor) { $peor = $ms }
            }
        }
    } finally { $sr.Close() }
    if (-not $primero) { return $null }
    $estilo = [Globalization.DateTimeStyles]'AssumeUniversal, AdjustToUniversal'
    $ini = [datetime]::ParseExact($primero, "yyyy-MM-dd'T'HH:mm:ss", $inv, $estilo).ToLocalTime()
    $fin = [datetime]::ParseExact($ultimo, "yyyy-MM-dd'T'HH:mm:ss", $inv, $estilo).ToLocalTime()
    $media = $null; $alLimite = $null
    if ($fps.Count -gt 0) {
        $media = ($fps | Measure-Object -Average).Average
        if ($cap) { $alLimite = @($fps | Where-Object { $_ -ge $cap - 0.3 }).Count / $fps.Count }
    }
    return [pscustomobject]@{
        Inicio = $ini; Fin = $fin; Minutos = [int][Math]::Round(($fin - $ini).TotalMinutes)
        Media = $media; Cap = $cap; AlLimite = $alLimite; Muestras = $fps.Count
        P95 = $(if ($p95.Count -gt 0) { Mediana $p95 } else { $null })
        Tirones = $tirones; Gordos = $gordos; Peor = $peor; Errores = $errores; Generador = $generador
    }
}

function Resumen-Partida {
    try { $a = Analizar-Log $logPath } catch { return "No se pudo leer logs\play.log ($($_.Exception.Message))." }
    $script:ultima = $a
    if (-not $a) { return 'Todavía no hay ninguna partida en logs\play.log.' }
    $r = New-Object System.Collections.Generic.List[string]
    $r.Add(('Partida del {0:dd/MM}, de {0:HH:mm} a {1:HH:mm} ({2} min)' -f $a.Inicio, $a.Fin, $a.Minutos))
    if ($null -ne $a.Media) {
        $linea = 'Fps reales: {0:N1} de media' -f $a.Media
        if ($a.Cap) { $linea += ', límite {0} (clavado el {1:P0} del tiempo)' -f $a.Cap, $a.AlLimite }
        $r.Add($linea)
    } else { $r.Add('Fps reales: no hay datos de juego (solo menús o pantallas de carga).') }
    if ($a.Generador) { $r.Add("Frame Generation: $($a.Generador)") }
    if ($a.P95) { $r.Add(('Regularidad: el 95 % de las imágenes del juego salen en menos de {0:N1} ms' -f $a.P95)) }
    if ($a.Tirones -gt 0) { $r.Add(('Tirones jugando: {0} (de 0,3 s o más: {1}); el peor, de {2:N2} s' -f $a.Tirones, $a.Gordos, ($a.Peor / 1000))) }
    else { $r.Add('Tirones jugando: ninguno') }
    $r.Add(('Errores en el log: {0}' -f $a.Errores))
    if ($equipo -eq 'mio' -and $a.Generador -eq 'FSR') { $r.Add(''); $r.Add('Ojo: generó con FSR. En tu NVIDIA la de DLSS se ve mejor (Gráficos).') }
    if ($null -ne $a.AlLimite -and $a.AlLimite -lt 0.85) { $r.Add(''); $r.Add('El juego no se mantuvo en su límite.') }
    return ($r -join "`r`n")
}

# ------------------------------------------------------------------------------- settings.ini y options.ini
$utf8 = New-Object System.Text.UTF8Encoding($false)
function Leer-Clave([string]$ruta, [string]$clave, [string]$porDefecto = 'default') {
    if (-not (Test-Path -LiteralPath $ruta)) { return $porDefecto }
    foreach ($l in [IO.File]::ReadAllLines($ruta)) {
        if ($l -match ('^\s*' + [regex]::Escape($clave) + '\s*=\s*(.*?)\s*$')) { return $Matches[1] }
    }
    return $porDefecto
}
function Poner-Clave([string]$ruta, [string]$clave, [string]$valor) {
    $lineas = New-Object System.Collections.Generic.List[string]
    $hecho = $false
    if (Test-Path -LiteralPath $ruta) {
        foreach ($l in [IO.File]::ReadAllLines($ruta)) {
            if (-not $hecho -and $l -match ('^\s*' + [regex]::Escape($clave) + '\s*=')) { $lineas.Add("$clave = $valor"); $hecho = $true }
            else { $lineas.Add($l) }
        }
    }
    if (-not $hecho) { $lineas.Add("$clave = $valor") }
    [IO.File]::WriteAllLines($ruta, $lineas, $utf8)
}

# ------------------------------------------------------------------------------- version de VODKA en uso
function Hash-De([string]$f) { if (Test-Path -LiteralPath $f) { return (Get-FileHash -LiteralPath $f -Algorithm SHA256).Hash } return $null }
function Version-Actual {
    $h = Hash-De $exeJuego
    foreach ($v in $versiones) { if ($h -and $h -eq (Hash-De (Join-Path $binDir $v.Archivo))) { return $v } }
    return $null
}
function Poner-Version($v) {
    if (Juego-Abierto) { throw 'Cierra el juego antes de cambiar de versión.' }
    # La que esta puesta y no tiene copia se guarda antes, para no perderla.
    if (-not (Version-Actual)) { Copy-Item $exeJuego (Join-Path $binDir ('vodka.exe.antes-' + (Get-Date -Format 'yyyyMMdd-HHmmss'))) }
    Copy-Item (Join-Path $binDir $v.Archivo) $exeJuego -Force
}

# ------------------------------------------------------------------------------- partidas anteriores (estadisticas)
function Partidas-Anteriores([int]$cuantas = 10) {
    $logs = @()
    if (Test-Path -LiteralPath $logPath) { $logs += Get-Item -LiteralPath $logPath }
    if (Test-Path -LiteralPath $logsAnt) { $logs += @(Get-ChildItem -LiteralPath $logsAnt -Filter 'play-*.log' | Sort-Object Name -Descending) }
    $res = New-Object System.Collections.Generic.List[object]
    foreach ($f in $logs) {
        if ($res.Count -ge $cuantas) { break }
        try { $a = Analizar-Log $f.FullName } catch { continue }
        if ($a -and $null -ne $a.Media -and $a.Minutos -ge 2) { $res.Add($a) }
    }
    return $res
}
