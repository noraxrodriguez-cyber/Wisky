# ---------------------------------------------------------------------------------------------------------------
# Partidas guardadas. Cada partida es data\7952987A\saves\...\SARCnnnn~<id>\v<n>\0, un archivo "ASAV": cabecera de
# 0x170 bytes (fecha de guardado en 0x20, nombre en UTF-16 en 0x28) y detras los datos del juego comprimidos y
# cifrados, que no se pueden editar. Aqui se listan, se copian y se restauran enteras.
function Leer-Partidas {
    $lista = New-Object System.Collections.Generic.List[object]
    if (-not (Test-Path -LiteralPath $savesDir)) { return $lista }
    foreach ($c in @(Get-ChildItem -LiteralPath $savesDir -Recurse -Directory | Where-Object { $_.Name -match '^SARC\d{4}~' })) {
        $ver = @(Get-ChildItem -LiteralPath $c.FullName -Directory | Where-Object { $_.Name -match '^v\d+$' } |
            Sort-Object { [int]$_.Name.Substring(1) } -Descending)
        if ($ver.Count -eq 0) { continue }
        $f = Join-Path $ver[0].FullName '0'
        if (-not (Test-Path -LiteralPath $f)) { continue }
        $b = New-Object byte[] 0x170
        $fs = [System.IO.File]::OpenRead($f)
        try { $n = $fs.Read($b, 0, $b.Length) } finally { $fs.Close() }
        if ($n -lt 0x170 -or [System.Text.Encoding]::ASCII.GetString($b, 0, 4) -ne 'ASAV') { continue }
        $nombre = [System.Text.Encoding]::Unicode.GetString($b, 0x28, 0x100).Split([char]0)[0]
        $tipo = 'Manual'
        if ($nombre -match '^\((.+?)\)\s*(.*)$') { $tipo = $Matches[1]; $nombre = $Matches[2] }
        $fecha = [DateTimeOffset]::FromUnixTimeSeconds([BitConverter]::ToUInt32($b, 0x20)).LocalDateTime
        $lista.Add([pscustomobject]@{ Nombre = $nombre; Tipo = $tipo; Fecha = $fecha
            Detalle = ('{0}  ·  {1:dd/MM/yyyy HH:mm}  ·  ranura {2}' -f $tipo, $fecha, [int]$c.Name.Substring(4, 4)) })
    }
    return ($lista | Sort-Object Fecha -Descending)
}

function Copiar-Partidas([string]$prefijo) {
    if (-not (Test-Path -LiteralPath $savesDir)) { return $null }
    $dest = Join-Path $copiasDir ($prefijo + (Get-Date -Format 'yyyyMMdd-HHmmss'))
    New-Item -ItemType Directory -Force -Path $dest | Out-Null
    Copy-Item -LiteralPath $savesDir -Destination (Join-Path $dest 'saves') -Recurse -Force
    return $dest
}

# Copia automatica antes de cada partida; se guardan las 20 ultimas.
function Copia-Automatica {
    $null = Copiar-Partidas 'auto-'
    @(Get-ChildItem -LiteralPath $copiasDir -Directory -Filter 'auto-*' | Sort-Object Name -Descending) |
        Select-Object -Skip 20 | ForEach-Object { Remove-Item -LiteralPath $_.FullName -Recurse -Force }
}

function Descripcion-Copia([System.IO.DirectoryInfo]$d) {
    $cuando = $d.CreationTime
    if ($d.Name -match '(\d{8}-\d{6})$') { $cuando = [datetime]::ParseExact($Matches[1], 'yyyyMMdd-HHmmss', $inv) }
    $tipo = switch -Regex ($d.Name) {
        '^auto-' { 'automática, antes de jugar' }
        '^manual-' { 'hecha a mano' }
        '^antes-de-restaurar-' { 'las que había antes de restaurar' }
        default { 'copia' }
    }
    return ('{0:dd/MM/yyyy HH:mm}   ({1})' -f $cuando, $tipo)
}

function Restaurar-Copia([string]$carpeta) {
    $src = Join-Path $carpeta 'saves'
    $antigua = -not (Test-Path -LiteralPath $src)
    if ($antigua) { $src = $carpeta }   # la primera copia (copia-partidas del 13/12) cambio "~" por "_" en los nombres
    $null = Copiar-Partidas 'antes-de-restaurar-'
    if (Test-Path -LiteralPath $savesDir) { Remove-Item -LiteralPath $savesDir -Recurse -Force }
    Copy-Item -LiteralPath $src -Destination $savesDir -Recurse -Force
    if ($antigua) {
        @(Get-ChildItem -LiteralPath $savesDir -Recurse -Directory | Where-Object { $_.Name -match '^(.+)_([0-9a-f]{16})$' }) |
            ForEach-Object { Rename-Item -LiteralPath $_.FullName -NewName ($_.Name -replace '^(.+)_([0-9a-f]{16})$', '$1~$2') }
    }
}

function Elegir-Copia {
    $copias = @(Get-ChildItem -LiteralPath $copiasDir -Directory -ErrorAction SilentlyContinue | Sort-Object CreationTime -Descending)
    if ($copias.Count -eq 0) { $null = Aviso 'Todavía no hay copias.'; return $null }
    $cuerpo = @'
<StackPanel Margin="24,0,24,22">
  <TextBlock Text="Elegir copia" FontSize="20" FontWeight="SemiBold" Margin="0,0,0,12"/>
  <ListBox x:Name="lista" Style="{StaticResource Lista}" Height="260"/>
  <StackPanel Orientation="Horizontal" HorizontalAlignment="Right" Margin="0,14,0,0">
    <Button x:Name="bNo" Style="{StaticResource Secundario}" Content="Cancelar" Width="120"/>
    <Button x:Name="bSi" Style="{StaticResource Secundario}" Content="Restaurar esta" Width="140" Foreground="#22D3EE"/>
  </StackPanel>
</StackPanel>
'@
    $d = Nueva-Ventana 'Elegir copia' $cuerpo 500
    $script:lbCopias = $d.FindName('lista')
    foreach ($c in $copias) { [void]$script:lbCopias.Items.Add((Descripcion-Copia $c)) }
    $script:lbCopias.SelectedIndex = 0
    $script:elegida = -1
    $d.FindName('bSi').Add_Click({ param($s, $e) $script:elegida = $script:lbCopias.SelectedIndex; ([Windows.Window]::GetWindow($s)).Close() })
    $d.FindName('bNo').Add_Click({ param($s, $e) ([Windows.Window]::GetWindow($s)).Close() })
    if ($script:win -and $script:win.IsVisible) { $d.Owner = $script:win; $d.WindowStartupLocation = 'CenterOwner' }
    if ($prueba) { return $null }
    [void]$d.ShowDialog()
    if ($script:elegida -lt 0) { return $null }
    return $copias[$script:elegida]
}
