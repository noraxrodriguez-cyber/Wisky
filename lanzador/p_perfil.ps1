
# ---------------------------------------------------------------------------------- perfilado (PGO) desde el lanzador
function Texto-Boton($boton, [string]$t) { try { $boton.Content.Children[1].Text = $t } catch {} }

function Final-Log {
    try {
        $ult = @(Get-Content -LiteralPath $logPath -Tail 40 -ErrorAction Stop | Where-Object { $_.Trim() } | Select-Object -Last 6)
        if ($ult.Count) {
            $lineas = $ult | ForEach-Object { $l = $_ -replace '\x1b\[[0-9;]*m', ''; if ($l.Length -gt 160) { $l.Substring(0, 160) + '...' } else { $l } }
            return "`n`nÚltimas líneas de logs\play.log:`n" + ($lineas -join "`n")
        }
    } catch {}
    return ''
}

function Revisar-Marca {
    # En el PC del amigo: si hay marca de perfilado pero bin\vodka.exe ya no es el perfilador (se descomprimio una
    # version nueva encima), la marca sobra.
    if ($equipo -ne 'amigo' -or -not (Test-Path $marcaPerfil)) { return }
    try {
        $perf = Join-Path $binDir 'vodka.exe.perfilar'
        if (-not (Test-Path $perf) -or (Hash-De $exeJuego) -ne (Hash-De $perf)) { Remove-Item $marcaPerfil -Force }
    } catch {}
}

function Estado-Perfil {
    $c = $script:c
    $en = Test-Path $marcaPerfil
    $c.bPerfilar.IsEnabled = $true
    if ($en) {
        $c.perfTexto.Text = 'Perfilado en marcha: ve a Jugar y juega 15-20 minutos. Cierra el juego desde su ventana y el lanzador hace el resto.'
        Texto-Boton $c.bPerfilar 'Cancelar el perfilado'
    } elseif ($equipo -eq 'mio') {
        $c.perfTexto.Text = 'Tu VODKA ya está perfilado con tu partida. Repítelo si cambias de driver, de versión o de forma de jugar.'
        Texto-Boton $c.bPerfilar 'Perfilar otra vez'
    } else {
        $origen = ''
        try { $origen = (Get-Content (Join-Path $binDir 'perfil-origen.txt') -TotalCount 1 -ErrorAction Stop).Trim() } catch {}
        if (-not (Test-Path (Join-Path $binDir 'vodka.exe.perfilar'))) {
            $c.perfTexto.Text = "Esta versión no trae el perfilador. Pídele a tu colega que publique una nueva de $nombreApp."
            $c.bPerfilar.IsEnabled = $false
        } elseif ($origen -eq 'amigo') {
            $c.perfTexto.Text = "Tu $nombreApp ya va optimizado con TU partida. Puedes repetirlo cuando quieras (por ejemplo, si cambias de driver)."
        } else {
            $c.perfTexto.Text = "Ahora $nombreApp va optimizado con la partida de tu colega. Con una partida tuya de perfilado quedará hecho a tu medida."
        }
        Texto-Boton $c.bPerfilar 'Empezar el perfilado'
    }
    $c.perfNota.Text = $(if ($equipo -eq 'mio') { 'Unos 35 min en total: 10 compilando, 15-20 jugando y 10 compilando otra vez. Mientras compila, el PC va cargado.' }
        else { "15-20 minutos jugando (algo más lento). Luego le mandas un archivo a tu colega y él te devuelve tu $nombreApp optimizado." })
}

function Boton-Perfilar {
    if (Juego-Abierto) { $null = Aviso 'Cierra el juego primero.' 'Aviso'; return }
    if (Test-Path $marcaPerfil) {
        if (-not (Aviso '¿Cancelar el perfilado? VODKA vuelve a la versión de antes y no se guarda nada.' 'Aviso' -SiNo)) { return }
        $antes = Join-Path $binDir $(if ($equipo -eq 'mio') { 'vodka.exe.antes-pgo' } else { 'vodka.exe.normal' })
        if (Test-Path $antes) { Copy-Item $antes $exeJuego -Force }
        Remove-Item $marcaPerfil -Force
        Poner-Estado 'Listo' '#34D399' 'Perfilado cancelado: VODKA vuelve a ir normal.'
        Estado-Perfil; $script:verHecha = $false; Marcar-Version
        return
    }
    if ($equipo -eq 'mio') {
        $pgo1 = Join-Path $aqui 'pgo\pgo-vodka-1.cmd'
        if (-not (Test-Path $pgo1)) { throw "No encuentro $pgo1" }
        if (-not (Aviso "$guiaPerfil`n`n¿Empiezo? Se abre una ventana que compila unos 10 minutos." 'Info' -SiNo)) { return }
        Start-Process -FilePath $pgo1 -WorkingDirectory (Split-Path $pgo1)
        Poner-Estado 'Compilando' '#FBBF24' 'Preparando el perfilado en otra ventana. Cuando ponga LISTO, pulsa Jugar.'
        $script:c.perfTexto.Text = 'Compilando el VODKA perfilador en otra ventana (unos 10 minutos). Cuando ponga LISTO, ve a Jugar.'
        $script:vigila.Start()
        return
    }
    $perf = Join-Path $binDir 'vodka.exe.perfilar'
    if (-not (Aviso "$guiaPerfil`n`n¿Empezamos?" 'Info' -SiNo)) { return }
    Copy-Item $exeJuego (Join-Path $binDir 'vodka.exe.normal') -Force
    Copy-Item $perf $exeJuego -Force
    if (Test-Path $perfilDir) { Get-ChildItem $perfilDir -Filter *.profraw | Remove-Item -Force }
    Set-Content -LiteralPath $marcaPerfil -Value "perfilado $(Get-Date)"
    Estado-Perfil; $script:verHecha = $false; Marcar-Version
    Poner-Estado 'Perfilando' '#FBBF24' 'Partida de perfilado: juega 15-20 min y cierra el juego desde su ventana.'
    $script:c.navJugar.IsChecked = $true
}

function Fin-Perfilado {
    if ($equipo -eq 'mio') {
        $pgo2 = Join-Path $aqui 'pgo\pgo-vodka-2.cmd'
        if (Aviso ('Partida de perfilado terminada. ¿Termino ahora el perfilado? Se abre una ventana y tarda unos 10 minutos; ' +
            'cuando ponga LISTO, VODKA ya irá optimizado para tu PC.') 'Info' -SiNo) {
            Start-Process -FilePath $pgo2 -WorkingDirectory (Join-Path $aqui 'pgo')
            Poner-Estado 'Optimizando' '#FBBF24' 'Terminando el perfilado en otra ventana.'
        }
        return
    }
    $raws = @(Get-ChildItem $perfilDir -Filter *.profraw -ErrorAction SilentlyContinue | Where-Object { $_.Length -gt 0 })
    if ($raws.Count -eq 0) {
        $null = Aviso ("No se guardó el perfil. Pasa si el juego se cierra con un error o desde el Administrador de tareas.`n`n" +
            'Pulsa Jugar otra vez, juega otro rato y ciérralo desde su ventana (la X o Alt+F4). Si prefieres dejarlo, en Herramientas pulsa "Cancelar el perfilado".') 'Aviso'
        return
    }
    $normal = Join-Path $binDir 'vodka.exe.normal'
    if (Test-Path $normal) { Copy-Item $normal $exeJuego -Force }
    Remove-Item $marcaPerfil -Force
    $zip = Join-Path ([Environment]::GetFolderPath('Desktop')) ('PERFIL-VODKA-{0:dd-MM-HHmm}.zip' -f (Get-Date))
    Compress-Archive -Path $raws.FullName -DestinationPath $zip -Force
    Get-ChildItem $perfilDir -Filter *.profraw | Remove-Item -Force -ErrorAction SilentlyContinue
    Start-Process explorer.exe -ArgumentList "/select,`"$zip`""
    Poner-Estado 'Listo' '#34D399' 'Perfil guardado en el escritorio.'
    $script:verHecha = $false
    $null = Aviso ("¡Perfilado hecho! Te he dejado en el escritorio este archivo:`n`n$(Split-Path -Leaf $zip)`n`n" +
        "Mándaselo a tu colega (por Discord o WhatsApp, como archivo). Cuando lo tenga listo te llegará como actualización: " +
        "al abrir el lanzador te avisará y la pones con un botón.`n`nMientras tanto, $nombreApp ya vuelve a ir normal.")
}

function Compilar-Amigo([string]$perfil) {
    $cmd = Join-Path $aqui 'amigo\compilar-amigo.cmd'
    if (-not (Test-Path $cmd)) { throw "No encuentro $cmd" }
    $txt = if ($perfil) { "Compilo el VODKA de tu amigo con SU perfil ($(Split-Path -Leaf $perfil)).`n`n" } else { "Rehago el VODKA de tu amigo con el último perfil que haya (el suyo si ya te lo mandó; si no, el tuyo).`n`n" }
    $txt += 'Se abre una ventana: tarda unos 10-25 minutos, deja Instalar WISKY.exe en tu escritorio y lo publica en GitHub para que a tu amigo le salga la actualización. Mejor no jugar mientras. ¿Empiezo?'
    if (-not (Aviso $txt 'Info' -SiNo)) { return }
    if ($perfil) { Start-Process -FilePath $cmd -ArgumentList "`"$perfil`"" -WorkingDirectory (Split-Path $cmd) }
    else { Start-Process -FilePath $cmd -WorkingDirectory (Split-Path $cmd) }
    $script:c.herrEstado.Text = 'Compilando el WISKY de tu amigo en otra ventana. Al acabar se publica como actualización.'
}
