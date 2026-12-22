
# ---------------------------------------------------------------------------- actualizaciones solas (WISKY, amigo)
# Las versiones se publican en GitHub (releases de noraxrodriguez-cyber/Wisky): cada una lleva WISKY-<version>.zip
# con la carpeta entera y su SHA-256 en las notas. El lanzador mira al abrirse si hay una nueva y la pone con un
# boton, sin tocar partidas, ajustes, logs, cache ni el perfilado.
$repoWisky = 'noraxrodriguez-cyber/Wisky'
$versionPath = Join-Path $aqui 'version.txt'
$script:nueva = $null

function Version-Local {
    try { return (Get-Content -LiteralPath $versionPath -TotalCount 1 -ErrorAction Stop).Trim() } catch { return '' }
}
function Num-Version([string]$t) {
    $v = $null
    if ([version]::TryParse(($t -replace '^[vV]', ''), [ref]$v)) { return $v }
    return [version]'0.0'
}

function En-Fondo([scriptblock]$trabajo, [object[]]$argumentos, [scriptblock]$alAcabar) {
    $ps = [PowerShell]::Create()
    [void]$ps.AddScript($trabajo)
    foreach ($a in $argumentos) { [void]$ps.AddArgument($a) }
    $h = $ps.BeginInvoke()
    $t = New-Object System.Windows.Threading.DispatcherTimer
    $t.Interval = [TimeSpan]::FromMilliseconds(300)
    $t.Tag = @{ PS = $ps; H = $h; Fin = $alAcabar }
    $t.Add_Tick({ param($s, $e)
        $st = $s.Tag
        if (-not $st.H.IsCompleted) { return }
        $s.Stop()
        $res = $null; $err = $null
        try {
            $res = @($st.PS.EndInvoke($st.H)) | Select-Object -First 1
            if ($st.PS.HadErrors -and -not $res) { $err = [string]($st.PS.Streams.Error | Select-Object -First 1) }
        } catch { $err = $_.Exception.Message }
        $st.PS.Dispose()
        try { & $st.Fin $res $err } catch {}
    })
    $t.Start()
}

$buscarWisky = {
    param($repo)
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    $r = Invoke-RestMethod -Uri "https://api.github.com/repos/$repo/releases/latest" -TimeoutSec 15 -Headers @{ 'User-Agent' = 'wisky-lanzador' }
    $zip = $r.assets | Where-Object { $_.name -like 'WISKY-*.zip' } | Select-Object -First 1
    $sha = if ($r.body -match 'SHA256:\s*([0-9a-fA-F]{64})') { $Matches[1].ToUpperInvariant() } else { '' }
    [pscustomobject]@{ Tag = [string]$r.tag_name; Fecha = [datetime]$r.published_at; Notas = [string]$r.body
        Url = [string]$zip.browser_download_url; Tam = [long]$zip.size; Sha = $sha }
}

$bajarWisky = {
    param($url, $dest)
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    $ProgressPreference = 'SilentlyContinue'
    Invoke-WebRequest -Uri $url -OutFile $dest -UseBasicParsing -TimeoutSec 900 -Headers @{ 'User-Agent' = 'wisky-lanzador' }
    (Get-FileHash -LiteralPath $dest -Algorithm SHA256).Hash
}

function Notas-Cortas([string]$n) {
    $l = @($n -split "`r?`n" | Where-Object { $_.Trim() -and $_ -notmatch '^SHA256:' } | Select-Object -First 6)
    return ($l -join "`n")
}

function Mostrar-Nueva($r) {
    $script:nueva = $r
    $script:c.actTexto.Text = "Hay una versión nueva: WISKY $($r.Tag) ($('{0:dd/MM}' -f $r.Fecha)). Tienes la $(Version-Local)."
    Texto-Boton $script:c.bAct 'Actualizar'
    Poner-Estado 'Nueva versión' '#FB923C' "Hay WISKY $($r.Tag): Herramientas → Actualizar."
}

function Buscar-Wisky([bool]$silencioso) {
    # (los scriptblocks de PowerShell no guardan las variables locales: lo que usa el final va en $script:)
    $script:buscaSilencio = $silencioso
    if (-not $silencioso) { $script:c.actTexto.Text = 'Buscando...' }
    En-Fondo $buscarWisky @($repoWisky) {
        param($r, $err)
        if ($err -or -not $r) {
            if (-not $script:buscaSilencio) { $script:c.actTexto.Text = "No se pudo mirar (sin Internet o GitHub no responde)." }
            return
        }
        $local = Version-Local
        if ($r.Url -and (Num-Version $r.Tag) -gt (Num-Version $local)) { Mostrar-Nueva $r }
        elseif (-not $script:buscaSilencio) { $script:c.actTexto.Text = "Tienes la última versión (WISKY $local)." }
    }
}

function Actualizar-Wisky {
    $r = $script:nueva
    if (-not $r) { Buscar-Wisky $false; return }
    if (Juego-Abierto) { $null = Aviso 'Cierra el juego antes de actualizar.' 'Aviso'; return }
    if (Test-Path $marcaPerfil) { $null = Aviso 'Tienes un perfilado a medias. Termínalo o cancélalo en Herramientas antes de actualizar.' 'Aviso'; return }
    if (-not $r.Sha) { $null = Aviso 'Esta versión no trae su comprobación (SHA-256). Avisa a tu colega: no la instalo.' 'Error'; return }
    $txt = "Actualizo a WISKY $($r.Tag) ($([math]::Round($r.Tam / 1MB)) MB).`n`n$(Notas-Cortas $r.Notas)`n`nTus partidas, ajustes y la carpeta del juego no se tocan. ¿Empiezo?"
    if (-not (Aviso $txt 'Info' -SiNo)) { return }
    $tmp = Join-Path $env:TEMP ('wisky-' + $r.Tag)
    New-Item -ItemType Directory -Force $tmp | Out-Null
    $zip = Join-Path $tmp 'wisky.zip'
    $script:zipWisky = $zip
    $script:c.bAct.IsEnabled = $false; $script:c.jugar.IsEnabled = $false
    $script:c.actTexto.Text = "Descargando WISKY $($r.Tag)... (no cierres el lanzador)"
    Poner-Estado 'Actualizando' '#FB923C' 'Descargando la versión nueva...'
    En-Fondo $bajarWisky @($r.Url, $zip) {
        param($hash, $err)
        try {
            if ($err -or -not $hash) { throw "No se pudo descargar: $err" }
            if ($hash -ne $script:nueva.Sha) { throw 'La descarga no coincide con la comprobación SHA-256: no la instalo.' }
            $script:c.actTexto.Text = 'Instalando...'
            $script:win.Dispatcher.Invoke([Action] {}, [Windows.Threading.DispatcherPriority]::Background)
            $dir = Join-Path (Split-Path $script:zipWisky) 'contenido'
            if (Test-Path $dir) { Remove-Item $dir -Recurse -Force }
            Expand-Archive -LiteralPath $script:zipWisky -DestinationPath $dir -Force
            if (-not (Test-Path (Join-Path $dir 'bin\vodka.exe'))) { throw 'El paquete descargado no está completo.' }
            $null = robocopy $dir $aqui /E /XF lanzador.ini options.ini game-dir.txt /XD data logs cache copias-partidas perfil /NFL /NDL /NJH /NJS /NP
            if ($LASTEXITCODE -ge 8) { throw "No se pudieron copiar los archivos (robocopy $LASTEXITCODE)." }
            Remove-Item (Split-Path $script:zipWisky) -Recurse -Force -ErrorAction SilentlyContinue
            try { Crear-Accesos } catch {}
            $null = Aviso "¡Listo! Ya tienes WISKY $($script:nueva.Tag). El lanzador se abre de nuevo."
            if (Test-Path $exeLanzador) { Start-Process -FilePath $exeLanzador -WorkingDirectory $aqui }
            else { Start-Process -FilePath (Join-Path $aqui 'Lanzador Vodka.cmd') -WorkingDirectory $aqui }
            $script:win.Close()
        } catch {
            $script:c.bAct.IsEnabled = $true; $script:c.jugar.IsEnabled = $true
            $script:c.actTexto.Text = "No se pudo actualizar: $($_.Exception.Message)"
            Poner-Estado 'Listo' '#34D399' 'La actualización no se hizo; sigues con la de antes.'
            $null = Aviso "No se pudo actualizar: $($_.Exception.Message)`n`nSigues con la versión de antes." 'Error'
        }
    }
}
