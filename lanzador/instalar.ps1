# Instalador de VODKA para este PC (preparado por Claude, 21/12/2026). Lo abre "INSTALAR WISKY.cmd".
# Hace todo solo: te pide la carpeta del juego, trae tus partidas si ya tenias otro larp o VODKA, descarga lo que
# VODKA necesita (de Microsoft, NVIDIA y AMD, comprobando cada archivo), crea WISKY.exe y los accesos directos.
# Se puede volver a ejecutar sin perder nada. Lo que hace queda en instalar.log.
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()
$aqui = $PSScriptRoot
$bin = Join-Path $aqui 'bin'
$log = Join-Path $aqui 'instalar.log'
"=== $(Get-Date)" | Add-Content $log

function Paso([string]$t) { Write-Host ''; Write-Host "==> $t" -ForegroundColor Cyan; Add-Content $log "==> $t" }
function Nota([string]$t, [string]$color = 'Gray') { Write-Host "    $t" -ForegroundColor $color; Add-Content $log "    $t" }
# Las ventanitas salen siempre delante de la consola (sin esto, a veces quedaban escondidas detras).
function Nuevo-Dueno {
    $f = New-Object System.Windows.Forms.Form -Property @{ TopMost = $true; ShowInTaskbar = $false; StartPosition = 'CenterScreen'
        Size = (New-Object System.Drawing.Size(1, 1)); FormBorderStyle = 'None'; Opacity = 0 }
    $f.Show(); $f.Activate()
    return $f
}
function Mensaje([string]$texto, [string]$botones = 'OK', [string]$icono = 'Information') {
    $f = Nuevo-Dueno
    try { return [System.Windows.Forms.MessageBox]::Show($f, $texto, 'Instalar WISKY', $botones, $icono) } finally { $f.Dispose() }
}
function Pregunta([string]$texto) {
    Nota '(Te he abierto una ventanita con una pregunta: contesta Sí o No)' 'Yellow'
    return (Mensaje $texto 'YesNo' 'Question') -eq 'Yes'
}
function Elegir-Carpeta([string]$texto) {
    $d = New-Object System.Windows.Forms.FolderBrowserDialog
    $d.Description = $texto
    $d.ShowNewFolderButton = $false
    Nota '(Te he abierto una ventana para elegir la carpeta)' 'Yellow'
    $f = Nuevo-Dueno
    $r = $d.ShowDialog($f)
    $f.Dispose()
    if ($r -eq 'OK') { return $d.SelectedPath }
    return $null
}

Clear-Host
Write-Host ''
Write-Host '  WISKY (VODKA)  -  instalador para Ryzen 7 2700X + RTX 3060' -ForegroundColor Magenta
Write-Host '  -------------------------------------------------'
try {
    if (-not (Test-Path (Join-Path $bin 'vodka.exe'))) { throw 'Falta bin\vodka.exe: descomprime el zip entero antes de instalar.' }
    if ($aqui -match '\\(Downloads|Descargas)\\[^\\]*\.zip' -or $aqui -like "$env:TEMP*") {
        throw 'Estás abriendo el instalador desde dentro del zip. Descomprímelo primero (clic derecho > Extraer todo) en una carpeta como C:\Juegos\VODKA.'
    }

    # 1) Procesador y grafica
    Paso 'Comprobando tu PC'
    $cpu = (Get-CimInstance Win32_Processor | Select-Object -First 1).Name.Trim()
    Nota "Procesador: $cpu"
    if ($cpu -notmatch 'AMD Ryzen') {
        Nota 'Ojo: este VODKA está compilado para procesadores AMD Ryzen. En otro procesador puede no arrancar.' 'Yellow'
    }
    $smi = Join-Path $env:SystemRoot 'System32\nvidia-smi.exe'
    if (Test-Path $smi) {
        $g = (& $smi --query-gpu=name,driver_version,memory.total --format=csv,noheader 2>$null | Select-Object -First 1)
        Nota "Gráfica: $g"
        $ver = ($g -split ',')[1].Trim()
        if ([version]$ver -lt [version]'616.92') {
            Nota "Tu driver de NVIDIA ($ver) es antiguo. Te recomiendo el 616.92 (no el 621.47, que va peor en este juego):" 'Yellow'
            Nota 'https://www.nvidia.com/es-es/drivers/  (busca la versión 616.92 de GeForce Game Ready)' 'Yellow'
        }
    } else {
        Nota 'No encuentro una gráfica NVIDIA. VODKA funcionará, pero sin DLSS.' 'Yellow'
    }

    # 2) Carpeta del juego
    Paso 'Carpeta del juego'
    $gameFile = Join-Path $aqui 'game-dir.txt'
    $juego = $null
    if (Test-Path $gameFile) {
        $prev = (Get-Content $gameFile -TotalCount 1).Trim()
        if (Test-Path (Join-Path $prev 'game_scarlett_master.exe')) { $juego = $prev; Nota "Ya estaba elegida: $juego" }
    }
    while (-not $juego) {
        $c = Elegir-Carpeta 'Elige la carpeta del JUEGO: la que tiene game_scarlett_master.exe y MicrosoftGame.config.'
        if (-not $c) { throw 'No elegiste la carpeta del juego.' }
        if (Test-Path (Join-Path $c 'game_scarlett_master.exe')) { $juego = $c }
        else {
            [void](Mensaje "En '$c' no está game_scarlett_master.exe. Elige la carpeta donde está." 'OK' 'Warning')
        }
    }
    Set-Content -LiteralPath $gameFile -Value $juego -Encoding ASCII
    Nota "Juego: $juego" 'Green'

    # 3) Partidas y ajustes del juego
    Paso 'Partidas guardadas'
    $data = Join-Path $aqui 'data'
    $titulo = Join-Path $data '7952987A'
    if (Test-Path (Join-Path $titulo 'saves')) {
        Nota 'Ya tienes partidas en esta carpeta: no se tocan.'
    } else {
        if (Pregunta "¿Tienes partidas de otro larp, LarpCity o VODKA que quieras traer?`n`nSí: eliges su carpeta 'data' (la que tiene dentro 7952987A). Se COPIAN; las de allí no se tocan.`nNo: empiezas con los ajustes recomendados.") {
            $origen = $null
            while (-not $origen) {
                $c = Elegir-Carpeta "Elige la carpeta 'data' de tu larp anterior (tiene dentro una carpeta 7952987A)."
                if (-not $c) { break }
                if (Test-Path (Join-Path $c '7952987A')) { $origen = $c }
                elseif ((Split-Path $c -Leaf) -eq '7952987A') { $origen = Split-Path $c -Parent }
                else { [void](Mensaje "En '$c' no hay ninguna carpeta 7952987A." 'OK' 'Warning') }
            }
            if ($origen) {
                New-Item -ItemType Directory -Force $data | Out-Null
                robocopy $origen $data /E /XF *.dmp /NFL /NDL /NJH /NJS /NP | Out-Null
                Nota "Partidas y ajustes copiados de $origen" 'Green'
                $st = Join-Path $titulo 'settings.ini'
                if (Test-Path $st) {
                    # La de DLSS no funciona en una RTX 3060: que genere FSR.
                    (Get-Content $st) -replace '^frame_generator\s*=.*$', 'frame_generator = fsr' | Set-Content $st -Encoding UTF8
                }
            }
        }
        if (-not (Test-Path (Join-Path $titulo 'settings.ini'))) {
            New-Item -ItemType Directory -Force $titulo | Out-Null
            Copy-Item (Join-Path $aqui 'settings-semilla.ini') (Join-Path $titulo 'settings.ini')
            Nota 'Ajustes recomendados puestos: DLSS equilibrado, Frame Generation 2x con FSR.' 'Green'
        }
    }

    # 4) Componentes de Microsoft, NVIDIA y AMD
    Paso 'Descargando componentes (D3D12 de Microsoft, DLSS de NVIDIA, FSR de AMD, SDL3)'
    $gr = Join-Path $aqui 'scripts\get-runtimes.ps1'
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $gr -Destination $bin -Components 'D3D12,DLSS,FSR,SDL3' 2>&1 |
        ForEach-Object { Nota "$_" }
    if ($LASTEXITCODE -ne 0) { throw 'No se pudieron descargar los componentes. Mira tu conexión y vuelve a abrir el instalador.' }
    foreach ($f in 'D3D12\D3D12Core.dll', 'dlss\nvngx_dlss.dll', 'fsr\amd_fidelityfx_framegeneration_dx12.dll') {
        if (-not (Test-Path (Join-Path $bin $f))) { throw "Falta bin\$f después de descargar." }
    }
    Nota 'Componentes descargados y comprobados.' 'Green'

    # 5) WISKY.exe (el lanzador, que se puede anclar a la barra de tareas) y accesos directos
    Paso 'Creando el lanzador WISKY.exe y los accesos directos'
    $csc = Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
    $exe = Join-Path $aqui 'WISKY.exe'
    $sma = [psobject].Assembly.Location
    $out = & $csc /nologo /target:winexe /optimize+ "/out:$exe" "/win32icon:$(Join-Path $bin 'wisky.ico')" `
        "/reference:$sma" /reference:System.Windows.Forms.dll (Join-Path $aqui 'WISKY.cs') 2>&1
    $sh = New-Object -ComObject WScript.Shell
    $destino = $exe
    if (-not (Test-Path $exe)) {
        Nota "No se pudo crear WISKY.exe ($($out -join ' ')); los accesos abren el lanzador igualmente." 'Yellow'
        $destino = $null
    }
    foreach ($v in @((Join-Path ([Environment]::GetFolderPath('Desktop')) 'VODKA.lnk'), (Join-Path ([Environment]::GetFolderPath('Programs')) 'VODKA.lnk'))) {
        try { if ((Test-Path $v) -and ((New-Object -ComObject WScript.Shell).CreateShortcut($v).WorkingDirectory -eq $aqui)) { Remove-Item $v -Force } } catch {}
    }
    foreach ($lnk in @((Join-Path ([Environment]::GetFolderPath('Desktop')) 'WISKY Fernando.lnk'),
                       (Join-Path ([Environment]::GetFolderPath('Programs')) 'WISKY Fernando.lnk'))) {
        $s = $sh.CreateShortcut($lnk)
        if ($destino) { $s.TargetPath = $destino }
        else {
            $s.TargetPath = Join-Path $env:SystemRoot 'System32\conhost.exe'
            $s.Arguments = "--headless powershell.exe -NoProfile -ExecutionPolicy Bypass -File `"$(Join-Path $aqui 'Lanzador Vodka.ps1')`""
        }
        $s.WorkingDirectory = $aqui
        $s.IconLocation = "$(Join-Path $bin 'wisky.ico'),0"
        $s.Description = 'Lanzador de WISKY Fernando'
        $s.Save()
    }
    Set-Content -LiteralPath (Join-Path $aqui 'Lanzador Vodka.cmd') -Encoding ASCII -Value @(
        '@echo off',
        'if exist "%~dp0WISKY.exe" (start "" "%~dp0WISKY.exe") else (start "" conhost.exe --headless powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0Lanzador Vodka.ps1")')
    Nota 'Accesos WISKY Fernando en el escritorio y en el menú Inicio.' 'Green'

    # 6) Cache de shaders del driver de NVIDIA (opcional, pide permiso de administrador)
    if ((Test-Path $smi) -and -not (Test-Path (Join-Path $aqui 'nv-perfil-hecho.txt'))) {
        Paso 'Cache de shaders de NVIDIA'
        if (Pregunta "¿Ajusto la caché de shaders de NVIDIA para este juego (como lo hace VODKA)?`n`nCarga más rápido y con menos tirones las veces siguientes. Windows te pedirá permiso de administrador una vez.") {
            try {
                $p = Start-Process -FilePath (Join-Path $bin 'vodka.exe') -ArgumentList 'nv-profile' -Verb RunAs -Wait -PassThru -WindowStyle Hidden
                if ($p.ExitCode -eq 0) { Set-Content (Join-Path $aqui 'nv-perfil-hecho.txt') "hecho $(Get-Date)"; Nota 'Caché de shaders de NVIDIA ajustada.' 'Green' }
                else { Nota "No se pudo cambiar la caché (código $($p.ExitCode)). No pasa nada: VODKA funciona igual." 'Yellow' }
            } catch { Nota 'Sin permiso de administrador: la caché se queda como estaba. VODKA funciona igual.' 'Yellow' }
        }
    }

    Paso 'LISTO'
    Nota 'Abre WISKY Fernando desde el escritorio. La primera partida tarda bastante en cargar (prepara los shaders una vez).' 'Green'
    Nota 'Para anclarlo a la barra de tareas: con el lanzador abierto, clic derecho en su icono > Anclar a la barra de tareas.' 'Green'
    Write-Host ''
    if ($destino) { Start-Process $destino -WorkingDirectory $aqui }
} catch {
    Write-Host ''
    Nota "ERROR: $($_.Exception.Message)" 'Red'
    Nota 'Puedes volver a abrir "INSTALAR WISKY.cmd" cuando lo arregles: no se pierde nada.' 'Red'
}
Write-Host ''
Read-Host 'Pulsa Enter para cerrar'
