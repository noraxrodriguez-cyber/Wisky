function Nueva-Ventana([string]$titulo, [string]$cuerpo, [int]$ancho, [int]$alto = 0) {
    $tam = if ($alto -gt 0) { 'Height="{0}"' -f $alto } else { 'SizeToContent="Height"' }
    $xaml = @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="$titulo" Width="$ancho" $tam WindowStyle="None" AllowsTransparency="True"
        Background="Transparent" ResizeMode="NoResize" WindowStartupLocation="CenterScreen"
        FontFamily="Segoe UI Variable Text, Segoe UI" FontSize="13" Foreground="#F1F2F6" UseLayoutRounding="True">
  <Window.Resources>$estilos</Window.Resources>
  <Border Margin="14" CornerRadius="20" BorderBrush="#2C2F3D" BorderThickness="1" ClipToBounds="True">
    <Border.Background>
      <LinearGradientBrush StartPoint="0,0" EndPoint="0,1">
        <GradientStop Color="#171821" Offset="0"/>
        <GradientStop Color="#101117" Offset="1"/>
      </LinearGradientBrush>
    </Border.Background>
    <Border.Effect>
      <DropShadowEffect BlurRadius="20" ShadowDepth="0" Opacity="0.6" Color="Black"/>
    </Border.Effect>
    <Grid>
      <Ellipse Width="340" Height="340" HorizontalAlignment="Right" VerticalAlignment="Top" Margin="0,-170,-150,0" IsHitTestVisible="False">
        <Ellipse.Fill>
          <RadialGradientBrush>
            <GradientStop Color="#558B5CF6" Offset="0"/>
            <GradientStop Color="#008B5CF6" Offset="1"/>
          </RadialGradientBrush>
        </Ellipse.Fill>
      </Ellipse>
      <Ellipse Width="280" Height="280" HorizontalAlignment="Left" VerticalAlignment="Bottom" Margin="-140,0,0,-150" IsHitTestVisible="False">
        <Ellipse.Fill>
          <RadialGradientBrush>
            <GradientStop Color="#3322D3EE" Offset="0"/>
            <GradientStop Color="#0022D3EE" Offset="1"/>
          </RadialGradientBrush>
        </Ellipse.Fill>
      </Ellipse>
      <DockPanel>
        <Grid x:Name="barra" DockPanel.Dock="Top" Height="40" Background="Transparent">
          <StackPanel Orientation="Horizontal" HorizontalAlignment="Right" Margin="0,6,8,0" VerticalAlignment="Top">
            <Button x:Name="bMin" Style="{StaticResource Icono}" Content="&#xE921;" ToolTip="Minimizar"/>
            <Button x:Name="bCerrarV" Style="{StaticResource Icono}" Content="&#xE8BB;" ToolTip="Cerrar"/>
          </StackPanel>
        </Grid>
        $cuerpo
      </DockPanel>
    </Grid>
  </Border>
</Window>
"@
    $w = [Windows.Markup.XamlReader]::Parse($xaml)
    $w.FindName('barra').Add_MouseLeftButtonDown({ param($s, $e) try { $script:arrastrar = $s; ([Windows.Window]::GetWindow($s)).DragMove() } catch {} })
    $w.FindName('bMin').Add_Click({ param($s, $e) ([Windows.Window]::GetWindow($s)).WindowState = 'Minimized' })
    $w.FindName('bCerrarV').Add_Click({ param($s, $e) ([Windows.Window]::GetWindow($s)).Close() })
    try {
        $ico = [System.Drawing.Icon]::ExtractAssociatedIcon($(if (Test-Path $exeLanzador) { $exeLanzador } else { $exeJuego }))
        $w.Icon = [System.Windows.Interop.Imaging]::CreateBitmapSourceFromHIcon($ico.Handle, [Windows.Int32Rect]::Empty,
            [System.Windows.Media.Imaging.BitmapSizeOptions]::FromEmptyOptions())
    } catch {}
    return $w
}

function Texto-Xml([string]$t) { return ([Security.SecurityElement]::Escape($t) -replace "`r`n", '&#10;' -replace "`n", '&#10;') }

# Mensaje con el mismo aspecto. Con -SiNo devuelve $true si se pulsa "Si".
function Aviso([string]$texto, [string]$tipo = 'Info', [switch]$SiNo) {
    $color = switch ($tipo) { 'Error' { '#F87171' } 'Aviso' { '#FBBF24' } default { '#22D3EE' } }
    $botones = if ($SiNo) {
        '<Button x:Name="bNo" Style="{StaticResource Secundario}" Content="Cancelar" Width="120"/>' +
        '<Button x:Name="bSi" Style="{StaticResource Secundario}" Content="Sí" Width="120" Foreground="#22D3EE"/>'
    } else { '<Button x:Name="bSi" Style="{StaticResource Secundario}" Content="Vale" Width="120"/>' }
    $cuerpo = @"
<StackPanel Margin="26,0,26,22">
  <TextBlock Text="$nombreApp" FontSize="12" FontWeight="SemiBold" Foreground="$color" Margin="0,0,0,8"/>
  <TextBlock Text="$(Texto-Xml $texto)" TextWrapping="Wrap" LineHeight="21" Foreground="#E4E6EE"/>
  <StackPanel Orientation="Horizontal" HorizontalAlignment="Right" Margin="0,18,0,0">$botones</StackPanel>
</StackPanel>
"@
    $d = Nueva-Ventana $nombreApp $cuerpo 520
    $script:respuesta = $false
    $d.FindName('bSi').Add_Click({ param($s, $e) $script:respuesta = $true; ([Windows.Window]::GetWindow($s)).Close() })
    if ($SiNo) { $d.FindName('bNo').Add_Click({ param($s, $e) ([Windows.Window]::GetWindow($s)).Close() }) }
    if ($script:win -and $script:win.IsVisible) { $d.Owner = $script:win; $d.WindowStartupLocation = 'CenterOwner' }
    if ($prueba) { return $true }
    [void]$d.ShowDialog()
    return $script:respuesta
}

# El juego es bin\vodka.exe; el lanzador (VODKA.exe) tiene el mismo nombre de proceso, asi que se mira la ruta.
function Juego-Abierto { return @(Get-Process -Name vodka -ErrorAction SilentlyContinue | Where-Object { $_.Path -like '*\bin\vodka.exe' }).Count -gt 0 }

function Leer-Config {
    $c = @{ modo = 'sin-stream'; fps = ''; fg = '1'; cerrar = '1'; contador = '0' }
    if (Test-Path -LiteralPath $cfgPath) {
        foreach ($l in Get-Content -LiteralPath $cfgPath) {
            if ($l -match '^\s*(\w+)\s*=\s*(.*?)\s*$') { $c[$Matches[1]] = $Matches[2] }
        }
    }
    return $c
}

function Guardar-Config([hashtable]$c) {
    $lineas = foreach ($k in ($c.Keys | Sort-Object)) { "$k=$($c[$k])" }
    Set-Content -LiteralPath $cfgPath -Value $lineas -Encoding ASCII
}

function Significado-Salida([int]$codigo) {
    switch ($codigo) {
        0 { return '' }
        101 { return 'El juego se cerró por un error interno. Mira el final de logs\play.log.' }
        (-1073740791) { return 'El juego se cerró por un error interno (0xC0000409). Mira el final de logs\play.log.' }
        (-1073741795) { return 'Este vodka.exe no es para este procesador (instrucción no válida, 0xC000001D).' }
        (-2005270523) { return 'La gráfica se reinició durante la partida (0x887A0005). Si se repite, avísame y lo miramos.' }
        (-1073741819) { return 'El juego se cerró por un fallo de memoria (0xC0000005). Mira logs\play.log.' }
        (-1073741515) { return 'Falta una DLL (0xC0000135): vuelve a poner los archivos de la carpeta bin.' }
        (-1073741510) { return 'Se cerró la ventana del juego a la fuerza (0xC000013A).' }
        default { return ('El juego terminó con el código {0} (0x{1}). Mira logs\play.log.' -f $codigo, $codigo.ToString('X8')) }
    }
}

function Mediana([System.Collections.Generic.List[double]]$v) {
    if ($v.Count -eq 0) { return $null }
    $o = $v.ToArray(); [Array]::Sort($o)
    return $o[[int][Math]::Floor(($o.Length - 1) / 2)]
}

function Percentil([System.Collections.Generic.List[double]]$v, [double]$q) {
    if ($v.Count -eq 0) { return $null }
    $o = $v.ToArray(); [Array]::Sort($o)
    return $o[[int][Math]::Round(($o.Length - 1) * $q)]
}

