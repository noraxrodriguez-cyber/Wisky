
function Rellenar-Partidas {
    $script:c.listaPartidas.Items.Clear()
    $gris = [Windows.Media.BrushConverter]::new().ConvertFromString('#9A9DAD')
    foreach ($p in @(Leer-Partidas)) {
        $sp = New-Object System.Windows.Controls.StackPanel
        $sp.Margin = '8,6'
        $t1 = New-Object System.Windows.Controls.TextBlock; $t1.Text = [string]$p.Nombre; $t1.FontWeight = 'SemiBold'
        $t2 = New-Object System.Windows.Controls.TextBlock; $t2.Text = [string]$p.Detalle; $t2.FontSize = 11; $t2.Foreground = $gris
        [void]$sp.Children.Add($t1); [void]$sp.Children.Add($t2)
        [void]$script:c.listaPartidas.Items.Add($sp)
    }
    $n = @(Get-ChildItem -LiteralPath $copiasDir -Directory -ErrorAction SilentlyContinue).Count
    $script:c.copias.Text = "Copias guardadas: $n (carpeta copias-partidas)"
}

function Fila-Stats($a) {
    $cap = if ($a.Cap) { $a.Cap } else { 30 }
    $ancho = [int][Math]::Round(170 * [Math]::Min(1, $a.Media / $cap))
    $color = if ($null -eq $a.AlLimite -or $a.AlLimite -ge 0.95) { '#34D399' } elseif ($a.AlLimite -ge 0.85) { '#FBBF24' } else { '#F87171' }
    $gen = if ($a.Generador) { $a.Generador } else { '—' }
    $reg = if ($a.P95) { '{0:N1} ms' -f $a.P95 } else { '—' }
    $clav = if ($null -ne $a.AlLimite) { '{0:P0}' -f $a.AlLimite } else { '—' }
    $xaml = @"
<Border xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" CornerRadius="14" Background="#1A1C26" BorderBrush="#2A2D3B" BorderThickness="1" Padding="16,10" Margin="0,0,0,8">
  <Grid>
    <Grid.ColumnDefinitions>
      <ColumnDefinition Width="130"/><ColumnDefinition Width="200"/><ColumnDefinition Width="*"/><ColumnDefinition Width="*"/><ColumnDefinition Width="*"/><ColumnDefinition Width="60"/>
    </Grid.ColumnDefinitions>
    <StackPanel VerticalAlignment="Center">
      <TextBlock Text="$('{0:ddd dd/MM}' -f $a.Inicio)" FontWeight="SemiBold" Foreground="#F1F2F6"/>
      <TextBlock Text="$('{0:HH:mm} · {1} min' -f $a.Inicio, $a.Minutos)" FontSize="11" Foreground="#8B8EA0"/>
    </StackPanel>
    <StackPanel Grid.Column="1" VerticalAlignment="Center">
      <TextBlock Text="$('{0:N1} de {1} fps' -f $a.Media, $cap)" FontSize="12" Foreground="#F1F2F6"/>
      <Grid Width="170" HorizontalAlignment="Left" Margin="0,4,0,0">
        <Border Height="6" CornerRadius="3" Background="#2A2D3B"/>
        <Border Height="6" CornerRadius="3" Background="$color" Width="$ancho" HorizontalAlignment="Left"/>
      </Grid>
    </StackPanel>
    <StackPanel Grid.Column="2" VerticalAlignment="Center"><TextBlock Text="$clav" FontWeight="SemiBold" Foreground="#F1F2F6"/><TextBlock Text="en su límite" FontSize="11" Foreground="#8B8EA0"/></StackPanel>
    <StackPanel Grid.Column="3" VerticalAlignment="Center"><TextBlock Text="$reg" FontWeight="SemiBold" Foreground="#F1F2F6"/><TextBlock Text="regularidad" FontSize="11" Foreground="#8B8EA0"/></StackPanel>
    <StackPanel Grid.Column="4" VerticalAlignment="Center"><TextBlock Text="$($a.Tirones)" FontWeight="SemiBold" Foreground="#F1F2F6"/><TextBlock Text="tirones" FontSize="11" Foreground="#8B8EA0"/></StackPanel>
    <Border Grid.Column="5" CornerRadius="8" Background="#262845" Padding="6,2" VerticalAlignment="Center" HorizontalAlignment="Right">
      <TextBlock Text="$gen" FontSize="11" Foreground="#C4B5FD"/>
    </Border>
  </Grid>
</Border>
"@
    return [Windows.Markup.XamlReader]::Parse($xaml)
}

function Rellenar-Stats {
    $script:c.listaStats.Children.Clear()
    $script:c.statsEstado.Text = 'Leyendo tus partidas...'
    $script:win.Dispatcher.Invoke([Action] {}, [Windows.Threading.DispatcherPriority]::Background)
    $lista = Partidas-Anteriores 10
    foreach ($a in $lista) { [void]$script:c.listaStats.Children.Add((Fila-Stats $a)) }
    if ($lista.Count -eq 0) { $script:c.statsEstado.Text = 'Todavía no hay partidas guardadas en los logs.' }
    else {
        $media = ($lista | Measure-Object -Property Media -Average).Average
        $tir = ($lista | Measure-Object -Property Tirones -Sum).Sum
        $min = ($lista | Measure-Object -Property Minutos -Sum).Sum
        $script:c.statsEstado.Text = ('{0} partidas, {1} h {2} min jugando: {3:N1} fps de media y {4} tirones en total.' -f $lista.Count, [int][Math]::Floor($min / 60), ($min % 60), $media, $tir)
    }
}

function Pintar-Ultima {
    try { $a = Analizar-Log $logPath } catch { $a = $null }
    $script:ultima = $a
    if (-not $a -or $null -eq $a.Media) { $script:c.ultFecha.Text = 'Todavía no hay datos'; return }
    $script:c.ultFecha.Text = ('{0:dddd dd/MM, HH:mm} · {1} min{2}' -f $a.Inicio, $a.Minutos, $(if ($a.Generador) { " · $($a.Generador)" }))
    $script:c.ultFps.Text = '{0:N1}' -f $a.Media
    $script:c.ultClav.Text = $(if ($null -ne $a.AlLimite) { '{0:P0}' -f $a.AlLimite } else { '—' })
    $script:c.ultReg.Text = $(if ($a.P95) { '{0:N1} ms' -f $a.P95 } else { '—' })
    $script:c.ultTir.Text = "$($a.Tirones)"
}

function Mostrar-Pagina([string]$nombre) {
    foreach ($p in 'pagJugar', 'pagGraficos', 'pagStats', 'pagPartidas', 'pagMods', 'pagHerr') {
        $el = $script:c[$p]
        if ($p -eq $nombre) {
            $el.Visibility = 'Visible'
            $anim = New-Object System.Windows.Media.Animation.DoubleAnimation(0, 1, [TimeSpan]::FromMilliseconds(220))
            $el.BeginAnimation([Windows.UIElement]::OpacityProperty, $anim)
        } else { $el.Visibility = 'Collapsed' }
    }
    if ($nombre -eq 'pagStats' -and -not $script:statsHechas) { $script:statsHechas = $true; try { Rellenar-Stats } catch { $script:c.statsEstado.Text = "No se pudieron leer: $($_.Exception.Message)" } }
    if ($nombre -eq 'pagMods') { try { Rellenar-Mods } catch { $script:c.modsEstado.Text = "No se pudieron leer: $($_.Exception.Message)" } }
    if ($nombre -eq 'pagPartidas') { try { Rellenar-Partidas } catch { $script:c.estadoP.Text = "No se pudieron leer: $($_.Exception.Message)" } }
    if ($nombre -eq 'pagHerr' -and -not $script:verHecha) { $script:verHecha = $true; Marcar-Version }
}

function Marcar-Version {
    $script:cargando = $true
    try {
        $actual = Version-Actual
        for ($k = 0; $k -lt $versiones.Count; $k++) {
            $rb = $script:c["ver$k"]
            $rb.Visibility = $(if (Test-Path (Join-Path $binDir $versiones[$k].Archivo)) { 'Visible' } else { 'Collapsed' })
            $rb.IsChecked = ($actual -and $actual.Archivo -eq $versiones[$k].Archivo)
        }
        $script:c.verNota.Text = $(if ($actual) { "En uso: $($actual.Titulo). $($actual.Nota)" } else { 'En uso: una versión sin copia guardada. Si eliges otra, se guarda antes.' })
        $libre = -not (Test-Path $marcaPerfil)
        for ($k = 0; $k -lt $versiones.Count; $k++) { $script:c["ver$k"].IsEnabled = $libre }
        if (-not $libre) { $script:c.verNota.Text = 'Durante el perfilado no se puede cambiar de versión.' }
    } finally { $script:cargando = $false }
}

try {
    $cfg = Leer-Config
    $win = Nueva-Ventana $nombreApp $cuerpo 1000 720
    $script:win = $win
    $c = @{}
    $nombres = @('version', 'pastilla', 'punto', 'estado', 'pantalla', 'menos', 'mas', 'numFps', 'consejo', 'chkFg', 'chkCerrar',
                 'chkContador', 'chkMedir', 'chkAuto', 'jugar', 'jugarTexto', 'ultFecha', 'ultFps', 'ultClav', 'ultReg', 'ultTir',
                 'pagJugar', 'pagGraficos', 'pagStats', 'pagPartidas', 'pagHerr', 'pagMods', 'navMods', 'chkVise', 'viseTexto', 'modsCuenta', 'listaMods', 'bInstalarMod', 'bCarpMods', 'bModsAct', 'modsEstado', 'navJugar', 'navGraficos', 'navStats', 'navPartidas', 'navHerr',
                 'graficosEstado', 'listaStats', 'statsEstado', 'bStatsAct', 'listaPartidas', 'copias', 'estadoP', 'bCopia', 'bRest',
                 'bCarpCopias', 'verNota', 'bCarpVodka', 'bCarpJuego', 'bLogs', 'bAncla', 'actTexto', 'bAct', 'herrEstado', 'lateral', 'perfTexto', 'perfNota', 'bPerfilar', 'bPerfGuia')
    for ($k = 0; $k -lt $versiones.Count; $k++) { $nombres += "ver$k" }
    if ($equipo -eq 'mio') { $nombres += 'bAmigoPerfil', 'bAmigoRar' }
    if ($equipo -eq 'amigo') { $nombres += 'chkInformes', 'infTexto', 'bInfPegar', 'bInfEnviar' }
    for ($j = 0; $j -lt $presupuestos.Count; $j++) { $nombres += "pr$j" }
    foreach ($n in $nombres) {
        $el = $win.FindName($n)
        if ($null -eq $el) { throw "Falta el elemento $n en la ventana" }
        $c[$n] = $el
    }
    $script:c = $c
    $radios = @(); $detalles = @()
    for ($i = 0; $i -lt $modos.Count; $i++) { $radios += $win.FindName("modo$i"); $detalles += $win.FindName("det$i") }
    $script:radios = $radios; $script:detalles = $detalles
    $script:fps = 30
    $script:cargando = $true
    $script:marcaPgo = $marcaPerfil
    Revisar-Marca
    # Mientras se compila el perfilador (mio), mira cada 5 s si ya esta listo.
    $script:vigila = New-Object System.Windows.Threading.DispatcherTimer
    $script:vigila.Interval = [TimeSpan]::FromSeconds(5)
    $script:vigila.Add_Tick({
        if (Test-Path $marcaPerfil) {
            $script:vigila.Stop(); Estado-Perfil; $script:verHecha = $false
            Poner-Estado 'Perfilando' '#FBBF24' 'Perfilador listo: pulsa Jugar y juega 15-20 min. Cierra el juego desde su ventana.'
        }
    })
    $c.lateral.Add_MouseLeftButtonDown({ try { $script:win.DragMove() } catch {} })

    try { $c.version.Text = "v0.8.1 · compilado para $nombrePc el {0:dd/MM}" -f (Get-Item -LiteralPath $exeJuego).LastWriteTime } catch { $c.version.Text = 'v0.8.1' }
    if ($equipo -eq 'amigo') {
        $vl = Version-Local
        $c.version.Text = "WISKY $(if ($vl) { $vl } else { '(sin versión)' }) · VODKA 0.8.1 para $nombrePc"
        $c.actTexto.Text = "Tienes WISKY $vl. Cada vez que abres el lanzador miro si hay una nueva."
        if (-not $prueba) {
            # Accesos con el nombre nuevo y, ya con la ventana a la vista, mirar si hay version nueva.
            try { if (Test-Path (Join-Path ([Environment]::GetFolderPath('Desktop')) 'VODKA.lnk')) { Crear-Accesos } } catch {}
            $win.Add_ContentRendered({ try { Buscar-Wisky $true } catch {} })
        }
    }

    function Modo-Elegido {
        foreach ($rb in $script:radios) { if ($rb.IsChecked) { return $modos[[int]$rb.Tag] } }
        return $modos[0]
    }
    function Actualizar-Textos {
        $fg = [bool]$script:c.chkFg.IsChecked
        for ($i = 0; $i -lt $modos.Count; $i++) {
            $m = $modos[$i]
            if ($fg) { $script:detalles[$i].Text = '{0} fps  ·  {1} en pantalla' -f $m.Fps, (2 * $m.Fps) }
            else { $script:detalles[$i].Text = '{0} fps' -f $m.Fps }
        }
        $script:c.numFps.Text = "$($script:fps)"
        if ($fg) { $script:c.pantalla.Text = '{0} en pantalla con Frame Generation' -f (2 * $script:fps) }
        else { $script:c.pantalla.Text = 'Sin Frame Generation' }
        $script:c.consejo.Text = (Modo-Elegido).Consejo
    }
    function Poner-Estado([string]$pastilla, [string]$color, [string]$texto) {
        $script:c.pastilla.Text = $pastilla
        $script:c.punto.Fill = [Windows.Media.BrushConverter]::new().ConvertFromString($color)
        $script:c.estado.Text = $texto
    }
    function Guardar-Todo {
        $m = Modo-Elegido
        Guardar-Config @{ modo = $m.Id; fps = "$($script:fps)"
            fg = $(if ($script:c.chkFg.IsChecked) { '1' } else { '0' }); cerrar = $(if ($script:c.chkCerrar.IsChecked) { '1' } else { '0' })
            contador = $(if ($script:c.chkContador.IsChecked) { '1' } else { '0' }); autofps = $(if ($script:c.chkAuto.IsChecked) { '1' } else { '0' }) }
    }

    # Estado inicial desde lanzador.ini
    $idx = 0
    for ($i = 0; $i -lt $modos.Count; $i++) { if ($modos[$i].Id -eq $cfg['modo']) { $idx = $i } }
    $radios[$idx].IsChecked = $true
    if ($cfg['fps'] -match '^\d+$' -and [int]$cfg['fps'] -ge 20 -and [int]$cfg['fps'] -le 60) { $script:fps = [int]$cfg['fps'] } else { $script:fps = $modos[$idx].Fps }
    $c.chkFg.IsChecked = ($cfg['fg'] -ne '0')
    $c.chkCerrar.IsChecked = ($cfg['cerrar'] -ne '0')
    $c.chkContador.IsChecked = ($cfg['contador'] -eq '1')
    $c.chkAuto.IsChecked = ($cfg['autofps'] -ne '0')
    $c.chkMedir.IsChecked = $false
    Actualizar-Textos
    Poner-Estado 'Listo' '#34D399' 'Elige cómo jugar y pulsa Jugar.'
    if (Test-Path $script:marcaPgo) { Poner-Estado 'Perfilando' '#FBBF24' 'Partida de perfilado: juega 15-20 min y cierra el juego desde su ventana.' }
    Estado-Perfil
    try { Pintar-Ultima } catch {}

    # Graficos: marcar lo que dice settings.ini y guardar al cambiar
    for ($i = 0; $i -lt $ajustes.Count; $i++) {
        $a = $ajustes[$i]
        $actual = Leer-Clave $settingsPath $a.Clave
        for ($j = 0; $j -lt $a.Op.Count; $j++) {
            $rb = $win.FindName("aj${i}_$j")
            $rb.Tag = "$i|$j"
            if ($a.Op[$j][0] -eq $actual) { $rb.IsChecked = $true }
            $rb.Add_Checked({ param($s, $e)
                if ($script:cargando) { return }
                try {
                    $p = ([string]$s.Tag).Split('|'); $aj = $ajustes[[int]$p[0]]; $op = $aj.Op[[int]$p[1]]
                    Poner-Clave $settingsPath $aj.Clave $op[0]
                    $script:c.graficosEstado.Text = "Guardado: $($aj.Titulo) = $($op[1])"
                } catch { $script:c.graficosEstado.Text = "No se pudo guardar: $($_.Exception.Message)" }
            })
        }
    }
    $presActual = Leer-Clave $optionsPath 'stream_budget'
    for ($j = 0; $j -lt $presupuestos.Count; $j++) {
        $rb = $c["pr$j"]; $rb.Tag = "$j"
        if ($presupuestos[$j][0] -eq $presActual) { $rb.IsChecked = $true }
        $rb.Add_Checked({ param($s, $e)
            if ($script:cargando) { return }
            try {
                $op = $presupuestos[[int]$s.Tag]
                Poner-Clave $optionsPath 'stream_budget' $op[0]
                $script:c.graficosEstado.Text = "Guardado: memoria para texturas = $($op[1])"
            } catch { $script:c.graficosEstado.Text = "No se pudo guardar: $($_.Exception.Message)" }
        })
    }

    # Herramientas: version
    for ($k = 0; $k -lt $versiones.Count; $k++) {
        $c["ver$k"].Tag = "$k"
        $c["ver$k"].Add_Checked({ param($s, $e)
            if ($script:cargando) { return }
            try {
                $v = $versiones[[int]$s.Tag]
                Poner-Version $v
                $script:c.verNota.Text = "En uso: $($v.Titulo). $($v.Nota)"
                $script:c.herrEstado.Text = "Puesta la versión: $($v.Titulo)."
            } catch {
                $script:c.herrEstado.Text = "No se pudo cambiar: $($_.Exception.Message)"
                $script:verHecha = $false; Marcar-Version
            }
        })
    }
    $script:cargando = $false

    # Navegacion
    $c.navJugar.Add_Checked({ Mostrar-Pagina 'pagJugar' })
    $c.navGraficos.Add_Checked({ Mostrar-Pagina 'pagGraficos' })
    $c.navStats.Add_Checked({ Mostrar-Pagina 'pagStats' })
    $c.navPartidas.Add_Checked({ Mostrar-Pagina 'pagPartidas' })
    $c.navHerr.Add_Checked({ Mostrar-Pagina 'pagHerr' })
    $c.navMods.Add_Checked({ Mostrar-Pagina 'pagMods' })
    $c.chkVise.Add_Click({
        try {
            if (Juego-Abierto) { throw 'Cierra el juego antes de cambiar los mods.' }
            if ($script:c.chkVise.IsChecked) {
                if (Test-Path $viseOn) { throw 'Ya estaba activado.' }
                Rename-Item -LiteralPath $viseOff 'xinput1_4.dll'
                $script:c.modsEstado.Text = 'VISE activado: la próxima partida carga los mods.'
            } else {
                if (Test-Path $viseOff) { throw 'Ya estaba desactivado.' }
                Rename-Item -LiteralPath $viseOn 'xinput1_4.dll.off'
                $script:c.modsEstado.Text = 'VISE desactivado: la próxima partida va sin mods.'
            }
        } catch { $script:c.modsEstado.Text = "No se pudo: $($_.Exception.Message)" }
        Rellenar-Mods
    })
    $c.bModsAct.Add_Click({ try { Rellenar-Mods; $script:c.modsEstado.Text = 'Lista actualizada.' } catch { $script:c.modsEstado.Text = "No se pudo: $($_.Exception.Message)" } })
    $c.bCarpMods.Add_Click({ try { $d = $(if (Test-Path $visePlugins) { $visePlugins } else { $binDir }); Start-Process explorer.exe -ArgumentList "`"$d`"" } catch {} })
    $c.bInstalarMod.Add_Click({
        try {
            Add-Type -AssemblyName System.Windows.Forms
            $d = New-Object System.Windows.Forms.OpenFileDialog
            $d.Title = 'Elige el mod (o varios archivos) para instalar'
            $d.Filter = 'Mods (*.asi;*.luau;*.dll;*.zip;*.rar;*.7z)|*.asi;*.luau;*.dll;*.zip;*.rar;*.7z|Todos los archivos (*.*)|*.*'
            $d.Multiselect = $true
            $d.InitialDirectory = (Join-Path $env:USERPROFILE 'Downloads')
            if ($d.ShowDialog() -ne 'OK') { return }
            $script:c.modsEstado.Text = 'Instalando...'
            $script:win.Dispatcher.Invoke([Action] {}, [Windows.Threading.DispatcherPriority]::Background)
            $hechos = Instalar-Mods $d.FileNames
            Rellenar-Mods
            $script:c.modsEstado.Text = 'Instalado: ' + ($hechos -join ' · ')
            $null = Aviso ("Mod instalado:`n`n" + ($hechos -join "`n") + "`n`nSe carga en la próxima partida. Si el juego se cierra, desactívalo aquí.")
        } catch { $script:c.modsEstado.Text = "No se pudo instalar: $($_.Exception.Message)"; $null = Aviso "No se pudo instalar: $($_.Exception.Message)" 'Error' }
    })
    $c.navJugar.IsChecked = $true

    foreach ($rb in $radios) { $rb.Add_Checked({ param($s, $e) try { $script:fps = $modos[[int]$s.Tag].Fps; Actualizar-Textos } catch {} }) }
    $c.chkFg.Add_Click({ try { Actualizar-Textos } catch {} })
    $c.menos.Add_Click({ if ($script:fps -gt 20) { $script:fps--; Actualizar-Textos } })
    $c.mas.Add_Click({ if ($script:fps -lt 60) { $script:fps++; Actualizar-Textos } })
    $c.chkAuto.Add_Click({ try { Guardar-Todo } catch {} })

    $c.bStatsAct.Add_Click({ try { Rellenar-Stats } catch { $script:c.statsEstado.Text = "No se pudieron leer: $($_.Exception.Message)" } })

    # Partidas
    $c.bCopia.Add_Click({
        try {
            $dest = Copiar-Partidas 'manual-'
            Rellenar-Partidas
            $script:c.estadoP.Text = $(if ($dest) { "Copia hecha: copias-partidas\$(Split-Path -Leaf $dest)" } else { 'No hay partidas que copiar.' })
        } catch { $null = Aviso "No se pudo hacer la copia: $($_.Exception.Message)" 'Error' }
    })
    $c.bRest.Add_Click({
        try {
            if (Juego-Abierto) { $null = Aviso 'Cierra el juego antes de restaurar partidas.' 'Aviso'; return }
            $cp = Elegir-Copia
            if (-not $cp) { return }
            $txt = "¿Volver a las partidas de la copia del $(Descripcion-Copia $cp)?`n`nLas partidas que tienes ahora se guardan antes en otra copia, así que puedes deshacerlo."
            if (-not (Aviso $txt 'Aviso' -SiNo)) { return }
            Restaurar-Copia $cp.FullName
            Rellenar-Partidas
            $script:c.estadoP.Text = 'Partidas restauradas. Las que había antes están en una copia "antes de restaurar".'
        } catch { $null = Aviso "No se pudo restaurar: $($_.Exception.Message)" 'Error' }
    })
    $c.bCarpCopias.Add_Click({ try { New-Item -ItemType Directory -Force -Path $copiasDir | Out-Null; Start-Process explorer.exe -ArgumentList "`"$copiasDir`"" } catch {} })

    # Herramientas
    $c.bCarpVodka.Add_Click({ try { Start-Process explorer.exe -ArgumentList "`"$aqui`"" } catch {} })
    $c.bCarpJuego.Add_Click({
        try {
            $g = (Get-Content (Join-Path $aqui 'game-dir.txt') -TotalCount 1).Trim()
            Start-Process explorer.exe -ArgumentList "`"$g`""
        } catch { $script:c.herrEstado.Text = 'No encuentro game-dir.txt con la carpeta del juego.' }
    })
    $c.bLogs.Add_Click({ try { Start-Process explorer.exe -ArgumentList "`"$(Join-Path $aqui 'logs')`"" } catch {} })
    $c.bAncla.Add_Click({
        try {
            Crear-Accesos
            $null = Aviso ("Hecho: $nombreApp está en el escritorio y en el menú Inicio.`n`nPara tenerlo en la barra de tareas: con este lanzador abierto, " +
                "haz clic derecho en su icono de la barra de tareas y pulsa ""Anclar a la barra de tareas"". Windows no deja que un programa se ancle solo.")
        } catch { $null = Aviso "No se pudieron crear los accesos: $($_.Exception.Message)" 'Error' }
    })
    $c.bAct.Add_Click({
        if ($equipo -eq 'amigo') {
            try { if ($script:nueva) { Actualizar-Wisky } else { Buscar-Wisky $false } } catch { $script:c.actTexto.Text = "No se pudo: $($_.Exception.Message)" }
            return
        }
        try {
            $script:c.actTexto.Text = 'Buscando...'
            $script:win.Dispatcher.Invoke([Action] {}, [Windows.Threading.DispatcherPriority]::Background)
            [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
            $r = Invoke-RestMethod -Uri 'https://api.github.com/repos/skuza-oss/vodka/releases/latest' -TimeoutSec 10 -Headers @{ 'User-Agent' = 'vodka-lanzador' }
            $tag = [string]$r.tag_name
            if ($tag -and $tag -ne 'v0.8.1') {
                $script:c.actTexto.Text = "Ha salido VODKA $tag ($('{0:dd/MM}' -f [datetime]$r.published_at)). $(if ($equipo -eq 'mio') { 'Dímelo y te lo compilo para tu PC con tus arreglos.' } else { 'Díselo a tu colega y te prepara la nueva.' })"
            } else { $script:c.actTexto.Text = 'Tienes la última versión (0.8.1).' }
        } catch { $script:c.actTexto.Text = "No se pudo mirar ($($_.Exception.Message))." }
    })

    # Informes a tu colega (WISKY)
    if ($equipo -eq 'amigo') {
        Estado-Informes
        $c.bInfPegar.Add_Click({
            try {
                $u = ([Windows.Clipboard]::GetText()).Trim()
                if (-not (Webhook-Valido $u)) { $null = Aviso 'Lo que tienes copiado no es un enlace de webhook de Discord. Copia entero el enlace que te pasó tu colega (empieza por https://discord.com/api/webhooks/) y vuelve a pulsar.' 'Aviso'; return }
                Guardar-Informes @{ url = $u; activo = '1' }
                Estado-Informes
                $null = Aviso 'Conectado. Al terminar cada partida tu colega recibirá un resumen y el log. Puedes apagarlo cuando quieras con el interruptor.'
            } catch { $script:c.infTexto.Text = "No se pudo: $($_.Exception.Message)" }
        })
        $c.chkInformes.Add_Click({
            if ($script:cargandoInf) { return }
            $i = Leer-Informes; $i.activo = $(if ($script:c.chkInformes.IsChecked) { '1' } else { '0' }); Guardar-Informes $i; Estado-Informes
        })
        $c.bInfEnviar.Add_Click({ try { Enviar-Informe 'Informe pedido a mano' (Resumen-Partida) } catch { $script:c.infTexto.Text = "No se pudo: $($_.Exception.Message)" } })
    }

    # Perfilado
    $c.bPerfGuia.Add_Click({ $null = Aviso $guiaPerfil })
    $c.bPerfilar.Add_Click({ try { Boton-Perfilar } catch { $null = Aviso "No se pudo: $($_.Exception.Message)" 'Error' } })
    if ($equipo -eq 'mio') {
        $c.bAmigoPerfil.Add_Click({
            try {
                Add-Type -AssemblyName System.Windows.Forms
                $d = New-Object System.Windows.Forms.OpenFileDialog
                $d.Title = 'Elige el PERFIL-VODKA que te mandó tu amigo'
                $d.Filter = 'Perfil de VODKA (*.zip)|*.zip'
                $d.InitialDirectory = (Join-Path $env:USERPROFILE 'Downloads')
                if ($d.ShowDialog() -ne 'OK') { return }
                Compilar-Amigo $d.FileName
            } catch { $null = Aviso "No se pudo: $($_.Exception.Message)" 'Error' }
        })
        $c.bAmigoRar.Add_Click({ try { Compilar-Amigo '' } catch { $null = Aviso "No se pudo: $($_.Exception.Message)" 'Error' } })
    }

    # Fin de partida
    $timer = New-Object System.Windows.Threading.DispatcherTimer
    $timer.Interval = [TimeSpan]::FromMilliseconds(1500)
    $script:timer = $timer
    $timer.Add_Tick({
        try {
            if ($script:juego -and $script:juego.HasExited) {
                $script:timer.Stop()
                $codigo = $script:juego.ExitCode
                $script:juego = $null
                $script:c.jugar.IsEnabled = $true
                $script:c.jugarTexto.Text = 'JUGAR'
                $script:c.pagGraficos.IsEnabled = $true; $script:c.pagHerr.IsEnabled = $true; $script:c.pagMods.IsEnabled = $true
                $script:win.WindowState = 'Normal'
                $script:win.Topmost = $true; [void]$script:win.Activate(); $script:win.Topmost = $false
                $resumen = Resumen-Partida
                try { Pintar-Ultima } catch {}
                $script:statsHechas = $false
                $significado = Significado-Salida $codigo
                if ($significado) {
                    Poner-Estado 'Cerrado con error' '#F87171' 'La partida terminó con un error.'
                    $null = Aviso ("$significado`n`n$resumen$(Final-Log)$(Pista-Mods)") 'Error'
                } else {
                    Poner-Estado 'Listo' '#34D399' 'Partida terminada.'
                    try {
                        $u = $script:ultima
                        if (-not (Test-Path $script:marcaPgo) -and $script:c.chkAuto.IsChecked -and $u -and $null -ne $u.AlLimite -and $u.AlLimite -lt 0.85 -and $u.Media -and $script:fps -gt 20) {
                            $nuevo = [int][Math]::Max(20, [Math]::Min($script:fps - 1, [Math]::Floor($u.Media) - 1))
                            if ($nuevo -lt $script:fps) {
                                $script:fps = $nuevo; Actualizar-Textos; Guardar-Todo
                                $resumen += "`r`n`r`nHe bajado a $nuevo fps para la próxima partida, para que vaya más regular."
                            }
                        }
                    } catch {}
                    $null = Aviso $resumen
                }
                if ($equipo -eq 'amigo') {
                    try {
                        $inf = Leer-Informes
                        if ($inf.activo -ne '0' -and (Webhook-Valido $inf.url)) {
                            $cab = $(if ($significado) { "❌ **Se cerró con error** (código $codigo): $significado" } else { '✅ Partida terminada bien' })
                            Enviar-Informe $cab $resumen
                        }
                    } catch {}
                }
                if (Test-Path $script:marcaPgo) { Fin-Perfilado }
                Estado-Perfil
            }
        } catch {
            $script:timer.Stop(); $script:c.jugar.IsEnabled = $true; $script:c.jugarTexto.Text = 'JUGAR'
            $script:c.estado.Text = "No se pudo leer cómo terminó la partida: $($_.Exception.Message)"
        }
    })

    $c.jugar.Add_Click({
        try {
            if (Juego-Abierto) { $null = Aviso 'El juego ya está abierto.'; return }
            if (-not (Test-Path -LiteralPath $launch)) { $null = Aviso "No encuentro $launch." 'Error'; return }
            try { Copia-Automatica } catch {}
            # Guarda el log de la partida anterior antes de que el juego lo sobrescriba (se conservan los 15 ultimos).
            try {
                if (Test-Path -LiteralPath $logPath) {
                    if (-not (Test-Path -LiteralPath $logsAnt)) { $null = New-Item -ItemType Directory -Path $logsAnt }
                    $t = (Get-Item -LiteralPath $logPath).LastWriteTime
                    Copy-Item -LiteralPath $logPath -Destination (Join-Path $logsAnt ('play-{0:yyyyMMdd-HHmmss}.log' -f $t)) -Force
                    Get-ChildItem -LiteralPath $logsAnt -Filter 'play-*.log' | Sort-Object Name -Descending |
                        Select-Object -Skip 15 | Remove-Item -Force -ErrorAction SilentlyContinue
                }
            } catch {}
            $m = Modo-Elegido
            try { Guardar-Todo } catch {}
            [Environment]::SetEnvironmentVariable('LANZADOR_MODO', $m.Titulo, 'Process')
            [Environment]::SetEnvironmentVariable('LANZADOR_FPS', "$($script:fps)", 'Process')
            [Environment]::SetEnvironmentVariable('LANZADOR_FG', $(if ($script:c.chkFg.IsChecked) { '2x' } else { 'off' }), 'Process')
            [Environment]::SetEnvironmentVariable('LANZADOR_CERRAR', $(if ($script:c.chkCerrar.IsChecked) { '1' } else { '0' }), 'Process')
            [Environment]::SetEnvironmentVariable('LANZADOR_CONTADOR', $(if ($script:c.chkContador.IsChecked) { 'mini' } else { $null }), 'Process')
            if ($equipo -eq 'amigo' -and (Test-Path $script:marcaPgo)) {
                New-Item -ItemType Directory -Force $perfilDir | Out-Null
                [Environment]::SetEnvironmentVariable('LLVM_PROFILE_FILE', (Join-Path $perfilDir 'vodka-%p.profraw'), 'Process')
            } else { [Environment]::SetEnvironmentVariable('LLVM_PROFILE_FILE', $null, 'Process') }
            [Environment]::SetEnvironmentVariable('MEDIR_GPU', $(if ($script:c.chkMedir.IsChecked) { '1' } else { $null }), 'Process')
            $script:juego = Start-Process -FilePath 'powershell.exe' -WorkingDirectory $aqui -WindowStyle Minimized -PassThru `
                -ArgumentList @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$launch`"", '-SeriesS')
            $null = $script:juego.Handle
            $script:c.jugar.IsEnabled = $false
            $script:c.jugarTexto.Text = 'JUGANDO...'
            $script:c.pagGraficos.IsEnabled = $false; $script:c.pagHerr.IsEnabled = $false; $script:c.pagMods.IsEnabled = $false
            Poner-Estado 'Jugando' '#FBBF24' ('{0}, {1} fps. Al cerrar el juego verás aquí el resumen.' -f $m.Titulo, $script:fps)
            $script:win.WindowState = 'Minimized'
            $script:timer.Start()
        } catch {
            $null = Aviso "No se pudo arrancar el juego: $($_.Exception.Message)" 'Error'
        }
    })

    if ($prueba) {
        # Prueba sin ventanas: construye los dialogos, recorre las paginas y hace los resumenes.
        $null = Aviso 'prueba'
        $null = Aviso 'prueba' 'Aviso' -SiNo
        foreach ($p in 'pagGraficos', 'pagStats', 'pagPartidas', 'pagMods', 'pagHerr', 'pagJugar') { Mostrar-Pagina $p }
        $res = Resumen-Partida
        Set-Content -LiteralPath (Join-Path $aqui 'lanzador-prueba.txt') -Value @('OK', $res, $script:c.statsEstado.Text, $script:c.verNota.Text, "Mods: $($script:c.modsCuenta.Text) / $($script:c.viseTexto.Text)") -Encoding UTF8
        return
    }
    [void]$win.ShowDialog()
} catch {
    if ($prueba) {
        Set-Content -LiteralPath (Join-Path $aqui 'lanzador-prueba.txt') -Value @('ERROR', $_.Exception.ToString(), $_.InvocationInfo.PositionMessage) -Encoding UTF8
        return
    }
    [void][System.Windows.MessageBox]::Show("El lanzador falló: $($_.Exception.Message)", $nombreApp)
}
