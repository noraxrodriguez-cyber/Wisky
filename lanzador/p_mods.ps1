
# ------------------------------------------------------------------------------------------------------------ mods
# Igual que la pagina Mods del lanzador oficial de VODKA (launcher/src-tauri/src/mods.rs):
#   VISE (cargador de mods): bin\xinput1_4.dll activo, bin\xinput1_4.dll.off apagado.
#   Plugins de VISE: bin\plugins\*.asi; apagados en bin\plugins\.disabled\.
#   Scripts de VISE: bin\scripts\*.luau; apagados en bin\scripts\.disabled\.
#   Mods nativos: bin\mods\*.dll|*.asi; apagados como <nombre>.disabled.
$modsBin = $binDir
$viseOn = Join-Path $modsBin 'xinput1_4.dll'
$viseOff = Join-Path $modsBin 'xinput1_4.dll.off'
$visePlugins = Join-Path $modsBin 'plugins'
$viseScripts = Join-Path $modsBin 'scripts'
$modsNativos = Join-Path $modsBin 'mods'

function Leer-Ini-Vise([string]$clave, [string]$defecto) {
    $f = Join-Path $modsBin 'vise.ini'
    if (Test-Path $f) {
        foreach ($l in Get-Content $f) {
            $t = ($l -split '[;#]')[0].Trim()
            if ($t -match "^$clave\s*=\s*(.+)$") { return $Matches[1].Trim() }
        }
    }
    return $defecto
}

function Lista-Mods {
    # Devuelve objetos: Tipo (plugin/script/nativo), Nombre, Activo, Ruta, Tam
    $r = @()
    $carpetas = @(
        @{ Tipo = 'plugin'; Dir = (Join-Path $modsBin (Leer-Ini-Vise 'plugins_dir' 'plugins')); Ext = '.asi' },
        @{ Tipo = 'script'; Dir = (Join-Path $modsBin (Leer-Ini-Vise 'scripts_dir' 'scripts')); Ext = '.luau' }
    )
    foreach ($cf in $carpetas) {
        foreach ($sub in @($cf.Dir, (Join-Path $cf.Dir '.disabled'))) {
            if (-not (Test-Path -LiteralPath $sub -PathType Container)) { continue }
            $aparcado = $sub -like '*\.disabled'
            foreach ($f in Get-ChildItem -LiteralPath $sub -File) {
                $nombre = $f.Name; $activo = -not $aparcado
                if ($nombre -match '^(.+)\.(off|disabled)$') { $nombre = $Matches[1]; $activo = $false }
                if ([IO.Path]::GetExtension($nombre) -ne $cf.Ext) { continue }
                $r += [pscustomobject]@{ Tipo = $cf.Tipo; Nombre = $nombre; Activo = $activo; Ruta = $f.FullName; Tam = $f.Length; Dir = $cf.Dir }
            }
        }
    }
    if (Test-Path -LiteralPath $modsNativos -PathType Container) {
        foreach ($f in Get-ChildItem -LiteralPath $modsNativos -File) {
            $nombre = $f.Name; $activo = $true
            if ($nombre -match '^(.+)\.(off|disabled)$') { $nombre = $Matches[1]; $activo = $false }
            if ([IO.Path]::GetExtension($nombre) -notin '.dll', '.asi') { continue }
            $r += [pscustomobject]@{ Tipo = 'nativo'; Nombre = $nombre; Activo = $activo; Ruta = $f.FullName; Tam = $f.Length; Dir = $modsNativos }
        }
    }
    return $r | Sort-Object Tipo, Nombre
}

function Cambiar-Mod($m, [bool]$activar) {
    if (Juego-Abierto) { throw 'Cierra el juego antes de cambiar los mods.' }
    if ($m.Tipo -eq 'nativo') {
        $destino = if ($activar) { Join-Path $m.Dir $m.Nombre } else { Join-Path $m.Dir "$($m.Nombre).disabled" }
    } else {
        if ($activar) { $destino = Join-Path $m.Dir $m.Nombre }
        else { $apar = Join-Path $m.Dir '.disabled'; New-Item -ItemType Directory -Force $apar | Out-Null; $destino = Join-Path $apar $m.Nombre }
    }
    if (Test-Path -LiteralPath $destino) { throw "Ya existe $destino (hay dos copias de $($m.Nombre))." }
    Move-Item -LiteralPath $m.Ruta -Destination $destino
}

function Estado-Vise {
    if (Test-Path $viseOn) { return 'on' }
    if (Test-Path $viseOff) { return 'off' }
    return 'no'
}

function Fila-Mod($m) {
    $g = New-Object System.Windows.Controls.Grid
    $g.Margin = '0,4'
    [void]$g.ColumnDefinitions.Add((New-Object System.Windows.Controls.ColumnDefinition -Property @{ Width = '*' }))
    [void]$g.ColumnDefinitions.Add((New-Object System.Windows.Controls.ColumnDefinition -Property @{ Width = 'Auto' }))
    $sp = New-Object System.Windows.Controls.StackPanel
    $t1 = New-Object System.Windows.Controls.TextBlock -Property @{ Text = $m.Nombre; FontWeight = 'SemiBold'; TextTrimming = 'CharacterEllipsis' }
    $tipo = switch ($m.Tipo) { 'plugin' { 'Plugin de VISE' } 'script' { 'Script de VISE (Luau)' } default { 'Mod nativo' } }
    $t2 = New-Object System.Windows.Controls.TextBlock -Property @{ Text = ('{0} · {1:N1} MB' -f $tipo, ($m.Tam / 1MB)); FontSize = 11
        Foreground = [Windows.Media.BrushConverter]::new().ConvertFromString('#8B8EA0') }
    [void]$sp.Children.Add($t1); [void]$sp.Children.Add($t2)
    [void]$g.Children.Add($sp)
    $cb = New-Object System.Windows.Controls.CheckBox
    $cb.Style = $script:win.FindResource('Interruptor')
    $cb.IsChecked = $m.Activo
    $cb.Tag = $m
    $cb.VerticalAlignment = 'Center'
    [System.Windows.Controls.Grid]::SetColumn($cb, 1)
    $cb.Add_Click({ param($s, $e)
        try {
            Cambiar-Mod $s.Tag ([bool]$s.IsChecked)
            $script:c.modsEstado.Text = "$($s.Tag.Nombre): $(if ($s.IsChecked) { 'activado' } else { 'desactivado' })."
        } catch { $script:c.modsEstado.Text = "No se pudo: $($_.Exception.Message)" }
        Rellenar-Mods
    })
    [void]$g.Children.Add($cb)
    return $g
}

function Rellenar-Mods {
    $c = $script:c
    $script:cargandoMods = $true
    try {
        $ev = Estado-Vise
        $c.chkVise.IsEnabled = ($ev -ne 'no')
        $c.chkVise.IsChecked = ($ev -eq 'on')
        $ver = ''
        try { $ver = (Get-Content (Join-Path $modsBin 'vise-bundle.json') -Raw | ConvertFrom-Json).version } catch {}
        $c.viseTexto.Text = switch ($ev) {
            'on' { "VISE $ver activado: al jugar se cargan los plugins y scripts activos de abajo." }
            'off' { "VISE $ver desactivado: el juego arranca sin ningún mod de VISE (lo más estable)." }
            default { 'VISE no está instalado. Puedes instalarlo con "Instalar mod" eligiendo su .zip.' }
        }
        $lista = @(Lista-Mods)
        $c.listaMods.Children.Clear()
        foreach ($m in $lista) { [void]$c.listaMods.Children.Add((Fila-Mod $m)) }
        if ($lista.Count -eq 0) {
            [void]$c.listaMods.Children.Add((New-Object System.Windows.Controls.TextBlock -Property @{ Text = 'No hay mods instalados.'
                Foreground = [Windows.Media.BrushConverter]::new().ConvertFromString('#8B8EA0') }))
        }
        $act = @($lista | Where-Object Activo).Count
        $c.modsCuenta.Text = "$($lista.Count) mods · $act activos"
        $c.listaMods.IsEnabled = ($ev -ne 'off') -or @($lista | Where-Object Tipo -eq 'nativo').Count -gt 0
    } finally { $script:cargandoMods = $false }
}

function Copiar-Dentro([string]$origen, [string]$destino) {
    New-Item -ItemType Directory -Force $destino | Out-Null
    $n = 0
    foreach ($i in Get-ChildItem -LiteralPath $origen -Force) {
        Copy-Item -LiteralPath $i.FullName -Destination $destino -Recurse -Force
        $n++
    }
    return $n
}

function Instalar-Mods([string[]]$archivos) {
    if (Juego-Abierto) { throw 'Cierra el juego antes de instalar mods.' }
    $hechos = New-Object System.Collections.Generic.List[string]
    $tmp = Join-Path $env:TEMP ('vodka-mod-' + [guid]::NewGuid().ToString('N').Substring(0, 8))
    New-Item -ItemType Directory -Force $tmp | Out-Null
    try {
        foreach ($a in $archivos) {
            $ext = [IO.Path]::GetExtension($a).ToLowerInvariant()
            $nombre = Split-Path -Leaf $a
            switch ($ext) {
                '.asi' { New-Item -ItemType Directory -Force $visePlugins | Out-Null; Copy-Item -LiteralPath $a $visePlugins -Force; $hechos.Add("$nombre → plugins de VISE") }
                '.luau' { New-Item -ItemType Directory -Force $viseScripts | Out-Null; Copy-Item -LiteralPath $a $viseScripts -Force; $hechos.Add("$nombre → scripts de VISE") }
                '.dll' { New-Item -ItemType Directory -Force $modsNativos | Out-Null; Copy-Item -LiteralPath $a $modsNativos -Force; $hechos.Add("$nombre → mods nativos") }
                { $_ -in '.zip', '.rar', '.7z' } {
                    $dest = Join-Path $tmp ([IO.Path]::GetFileNameWithoutExtension($a))
                    New-Item -ItemType Directory -Force $dest | Out-Null
                    if ($ext -eq '.zip') { Expand-Archive -LiteralPath $a -DestinationPath $dest -Force }
                    else {
                        $un = @('C:\Program Files\WinRAR\UnRAR.exe', 'C:\Program Files\WinRAR\WinRAR.exe') | Where-Object { Test-Path $_ } | Select-Object -First 1
                        if ($ext -eq '.7z') { $un = @('C:\Program Files\7-Zip\7z.exe') | Where-Object { Test-Path $_ } | Select-Object -First 1 }
                        if (-not $un) { throw "Para abrir $nombre necesito $(if ($ext -eq '.7z') { '7-Zip' } else { 'WinRAR' })." }
                        $argsX = if ($un -like '*7z.exe') { @('x', '-y', "-o`"$dest`"", "`"$a`"") } else { @('x', '-y', '-ibck', "`"$a`"", "`"$dest\`"") }
                        $p = Start-Process -FilePath $un -ArgumentList $argsX -Wait -PassThru -WindowStyle Hidden
                        if ($p.ExitCode -ne 0) { throw "No se pudo descomprimir $nombre (código $($p.ExitCode))." }
                    }
                    $hechos.AddRange([string[]](Instalar-Desde-Carpeta $dest $nombre))
                }
                default { throw "No sé qué hacer con $nombre. Vale: .asi, .luau, .dll, .zip, .rar o .7z." }
            }
        }
    } finally { Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue }
    return $hechos
}

function Instalar-Desde-Carpeta([string]$raiz, [string]$nombre) {
    $r = New-Object System.Collections.Generic.List[string]
    # 1) VISE entero (lleva vise-bundle.json): se copia a bin, sin pisar los ajustes del usuario.
    $bundle = Get-ChildItem -LiteralPath $raiz -Recurse -Filter 'vise-bundle.json' -File | Select-Object -First 1
    if ($bundle) {
        $base = $bundle.DirectoryName
        $guardar = @('vise.ini', 'plugins\vise-menu-settings.json', 'plugins\vise-mnk.ini')
        foreach ($g in $guardar) { $p = Join-Path $base $g; if ((Test-Path $p) -and (Test-Path (Join-Path $modsBin $g))) { Remove-Item $p -Force } }
        $sigueOff = (Test-Path $viseOff) -and -not (Test-Path $viseOn)
        Copiar-Dentro $base $modsBin | Out-Null
        if ($sigueOff -and (Test-Path $viseOn)) { Remove-Item $viseOff -Force; Rename-Item $viseOn 'xinput1_4.dll.off' }
        $r.Add("$nombre → VISE instalado/actualizado (tus ajustes de VISE se conservan)")
        return $r
    }
    # 2) Plugins: cada carpeta con .asi se copia entera (con sus carpetas de datos) a plugins.
    $dirsAsi = @(Get-ChildItem -LiteralPath $raiz -Recurse -Filter '*.asi' -File | Where-Object { $_.FullName -notlike '*\.disabled\*' } |
        ForEach-Object { $_.DirectoryName } | Sort-Object -Unique)
    foreach ($d in $dirsAsi) { Copiar-Dentro $d $visePlugins | Out-Null; $r.Add("$nombre → plugins de VISE ($((Get-ChildItem -LiteralPath $d -Filter *.asi).Name -join ', '))") }
    # 3) Scripts Luau.
    $luau = @(Get-ChildItem -LiteralPath $raiz -Recurse -Filter '*.luau' -File)
    foreach ($f in $luau) {
        if ($dirsAsi -contains $f.DirectoryName) { continue }
        New-Item -ItemType Directory -Force $viseScripts | Out-Null; Copy-Item -LiteralPath $f.FullName $viseScripts -Force
        $r.Add("$nombre → script $($f.Name)")
    }
    # 4) DLL sueltas (no junto a un .asi): mods nativos.
    foreach ($f in Get-ChildItem -LiteralPath $raiz -Recurse -Filter '*.dll' -File) {
        if ($dirsAsi -contains $f.DirectoryName) { continue }
        New-Item -ItemType Directory -Force $modsNativos | Out-Null; Copy-Item -LiteralPath $f.FullName $modsNativos -Force
        $r.Add("$nombre → mod nativo $($f.Name)")
    }
    if ($r.Count -eq 0) { throw "En $nombre no hay ningún mod (.asi, .luau o .dll)." }
    return $r
}

function Pista-Mods {
    # Si el cierre con error vino de un mod, dilo.
    try {
        $t = (Get-Content -LiteralPath $logPath -Tail 60 -ErrorAction Stop) -join "`n"
        if ($t -match 'vise_core\.dll|vise-[a-z]+\.asi|\.asi\+0x|ViceHook\.dll') {
            return "`n`nOJO: el cierre vino de un mod (VISE). Si se repite, desactívalo en la página Mods."
        }
    } catch {}
    return ''
}
