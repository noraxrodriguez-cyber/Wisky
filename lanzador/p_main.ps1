
# ------------------------------------------------------------------------------------------------ ventana principal
$ico = 'FontFamily="Segoe Fluent Icons, Segoe MDL2 Assets"'
function Nav([string]$nombre, [string]$glifo, [string]$texto) {
    return @"
<RadioButton x:Name="$nombre" Style="{StaticResource Nav}" GroupName="nav">
  <StackPanel Orientation="Horizontal">
    <TextBlock Text="$glifo" $ico FontSize="16" Width="26" VerticalAlignment="Center"/>
    <TextBlock Text="$texto" VerticalAlignment="Center"/>
  </StackPanel>
</RadioButton>
"@
}
function Tarjeta-Inicio([string]$margen = '0,0,0,12') { return "<Border CornerRadius=`"16`" Background=`"#1A1C26`" BorderBrush=`"#2A2D3B`" BorderThickness=`"1`" Padding=`"18,14`" Margin=`"$margen`">" }
function Seccion([string]$t) { return "<TextBlock Text=`"$(Texto-Xml $t)`" FontSize=`"11`" FontWeight=`"SemiBold`" Foreground=`"#8B8EA0`" Margin=`"4,6,0,6`"/>" }
function Fila([string]$titulo, [string]$desc, [string]$derecha) {
    $d = if ($desc) { "<TextBlock Text=`"$(Texto-Xml $desc)`" FontSize=`"11`" Foreground=`"#8B8EA0`" TextWrapping=`"Wrap`"/>" } else { '' }
    return @"
<Grid Margin="0,6">
  <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
  <StackPanel VerticalAlignment="Center" Margin="0,0,16,0"><TextBlock Text="$(Texto-Xml $titulo)" FontWeight="SemiBold"/>$d</StackPanel>
  <WrapPanel Grid.Column="1" VerticalAlignment="Center" HorizontalAlignment="Right">$derecha</WrapPanel>
</Grid>
"@
}
function Interruptor([string]$nombre, [string]$titulo, [string]$desc) {
    return "<CheckBox x:Name=`"$nombre`" Style=`"{StaticResource Interruptor}`"><StackPanel><TextBlock Text=`"$(Texto-Xml $titulo)`"/><TextBlock Text=`"$(Texto-Xml $desc)`" FontSize=`"11`" Foreground=`"#8B8EA0`"/></StackPanel></CheckBox>"
}
function Boton([string]$nombre, [string]$glifo, [string]$texto, [string]$tip = '') {
    return "<Button x:Name=`"$nombre`" Style=`"{StaticResource Secundario}`" ToolTip=`"$(Texto-Xml $tip)`"><StackPanel Orientation=`"Horizontal`"><TextBlock Text=`"$glifo`" $ico FontSize=`"14`" Foreground=`"#22D3EE`" VerticalAlignment=`"Center`" Margin=`"0,0,8,0`"/><TextBlock Text=`"$(Texto-Xml $texto)`" VerticalAlignment=`"Center`"/></StackPanel></Button>"
}

# --- Pagina Jugar
$tarjetas = ''
for ($i = 0; $i -lt $modos.Count; $i++) {
    $m = $modos[$i]
    $tarjetas += @"
<RadioButton x:Name="modo$i" Style="{StaticResource Tarjeta}" GroupName="modo" Tag="$i">
  <StackPanel>
    <TextBlock Text="$(Texto-Xml $m.Titulo)" FontSize="15" FontWeight="SemiBold"/>
    <TextBlock x:Name="det$i" FontSize="12" Foreground="#22D3EE" Margin="0,3,0,2"/>
    <TextBlock Text="$(Texto-Xml $m.Nota)" FontSize="11" Foreground="#9A9DAD" TextWrapping="Wrap"/>
  </StackPanel>
</RadioButton>
"@
}
function Dato([string]$nombre, [string]$titulo) {
    return "<StackPanel Margin=`"0,0,8,0`"><TextBlock x:Name=`"$nombre`" Text=`"–`" FontSize=`"22`" FontWeight=`"SemiBold`"/><TextBlock Text=`"$(Texto-Xml $titulo)`" FontSize=`"11`" Foreground=`"#8B8EA0`"/></StackPanel>"
}
$pagJugar = @"
<ScrollViewer x:Name="pagJugar" VerticalScrollBarVisibility="Auto">
<StackPanel Margin="0,0,10,0">
  <TextBlock Text="Jugar" FontSize="26" FontWeight="SemiBold"/>
  <TextBlock x:Name="consejo" FontSize="12" Foreground="#8B8EA0" TextWrapping="Wrap" Margin="0,2,0,10"/>
  <UniformGrid Columns="4" Margin="-5,0">$tarjetas</UniformGrid>
  <Grid Margin="0,10,0,0">
    <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="12"/><ColumnDefinition Width="1.6*"/></Grid.ColumnDefinitions>
    $(Tarjeta-Inicio '0')
      <StackPanel VerticalAlignment="Center">
        <TextBlock Text="Fps reales" FontWeight="SemiBold"/>
        <StackPanel Orientation="Horizontal" Margin="0,6,0,2" HorizontalAlignment="Left">
          <Button x:Name="menos" Style="{StaticResource Paso}" Content="&#xE738;"/>
          <TextBlock x:Name="numFps" Text="30" FontSize="30" FontWeight="SemiBold" Width="56" TextAlignment="Center" VerticalAlignment="Center"/>
          <Button x:Name="mas" Style="{StaticResource Paso}" Content="&#xE710;"/>
        </StackPanel>
        <TextBlock x:Name="pantalla" FontSize="11" Foreground="#8B8EA0"/>
      </StackPanel>
    </Border>
    <Border Grid.Column="2" CornerRadius="16" Background="#1A1C26" BorderBrush="#2A2D3B" BorderThickness="1" Padding="18,8">
      <StackPanel>
        $(Interruptor 'chkFg' 'Frame Generation' 'El doble de imágenes en pantalla')
        $(Interruptor 'chkCerrar' 'Cerrar programas que sobran' 'Nunca Discord ni SteelSeries')
        $(Interruptor 'chkContador' 'Contador de fps' 'F9 lo quita o lo pone')
      </StackPanel>
    </Border>
  </Grid>
  <Button x:Name="jugar" Style="{StaticResource Principal}" Margin="0,14,0,14">
    <StackPanel Orientation="Horizontal">
      <TextBlock Text="&#xE768;" $ico FontSize="18" VerticalAlignment="Center" Margin="0,0,10,0"/>
      <TextBlock x:Name="jugarTexto" Text="JUGAR" VerticalAlignment="Center"/>
    </StackPanel>
  </Button>
  $(Tarjeta-Inicio '0')
    <StackPanel>
      <Grid>
        <TextBlock Text="Última partida" FontWeight="SemiBold"/>
        <TextBlock x:Name="ultFecha" HorizontalAlignment="Right" FontSize="11" Foreground="#8B8EA0"/>
      </Grid>
      <UniformGrid Columns="4" Margin="0,10,0,0">
        $(Dato 'ultFps' 'fps de media')
        $(Dato 'ultClav' 'en su límite')
        $(Dato 'ultReg' 'regularidad (95 %)')
        $(Dato 'ultTir' 'tirones jugando')
      </UniformGrid>
    </StackPanel>
  </Border>
</StackPanel>
</ScrollViewer>
"@

# --- Pagina Graficos
$gruposXaml = ''
$grupoActual = $null
for ($i = 0; $i -lt $ajustes.Count; $i++) {
    $a = $ajustes[$i]
    if ($a.Grupo -ne $grupoActual) {
        if ($grupoActual) { $gruposXaml += '</StackPanel></Border>' }
        $gruposXaml += (Seccion $a.Grupo.ToUpper()) + (Tarjeta-Inicio) + '<StackPanel>'
        $grupoActual = $a.Grupo
    }
    $chips = ''
    for ($j = 0; $j -lt $a.Op.Count; $j++) {
        $chips += "<RadioButton x:Name=`"aj${i}_$j`" Style=`"{StaticResource Chip}`" GroupName=`"aj$i`" Content=`"$(Texto-Xml $a.Op[$j][1])`"/>"
    }
    $gruposXaml += Fila $a.Titulo $a.Desc $chips
}
$gruposXaml += '</StackPanel></Border>'
$chipsPres = ''
for ($j = 0; $j -lt $presupuestos.Count; $j++) {
    $chipsPres += "<RadioButton x:Name=`"pr$j`" Style=`"{StaticResource Chip}`" GroupName=`"pres`" Content=`"$(Texto-Xml $presupuestos[$j][1])`"/>"
}
$pagGraficos = @"
<ScrollViewer x:Name="pagGraficos" VerticalScrollBarVisibility="Auto" Visibility="Collapsed">
<StackPanel Margin="0,0,10,0">
  <TextBlock Text="Gráficos" FontSize="26" FontWeight="SemiBold"/>
  <TextBlock Text="Se guardan al momento y valen desde la próxima partida. Con el juego abierto, usa su menú (F10)." FontSize="12" Foreground="#8B8EA0" TextWrapping="Wrap" Margin="0,2,0,6"/>
  $gruposXaml
  $(Seccion 'MEMORIA')
  $(Tarjeta-Inicio)
    $(Fila 'Memoria para texturas' $textoMemoria $chipsPres)
  </Border>
  <TextBlock x:Name="graficosEstado" FontSize="11" Foreground="#22D3EE" Margin="4,0,0,8"/>
</StackPanel>
</ScrollViewer>
"@

# --- Pagina Estadisticas
$pagStats = @"
<ScrollViewer x:Name="pagStats" VerticalScrollBarVisibility="Auto" Visibility="Collapsed">
<StackPanel Margin="0,0,10,0">
  <Grid>
    <TextBlock Text="Estadísticas" FontSize="26" FontWeight="SemiBold"/>
    $((Boton 'bStatsAct' '&#xE72C;' 'Actualizar' 'Vuelve a leer los logs de tus partidas.') -replace 'Style=', 'HorizontalAlignment="Right" Style=')
  </Grid>
  <TextBlock Text="Tus últimas partidas de más de 2 minutos (se guardan los logs de las 15 últimas)." FontSize="12" Foreground="#8B8EA0" Margin="0,2,0,12"/>
  <StackPanel x:Name="listaStats"/>
  <TextBlock x:Name="statsEstado" FontSize="12" Foreground="#8B8EA0" Margin="4,8,0,0" TextWrapping="Wrap"/>
</StackPanel>
</ScrollViewer>
"@

# --- Pagina Partidas
$pagPartidas = @"
<DockPanel x:Name="pagPartidas" Visibility="Collapsed" Margin="0,0,10,0">
  <StackPanel DockPanel.Dock="Top">
    <TextBlock Text="Partidas guardadas" FontSize="26" FontWeight="SemiBold"/>
    <TextBlock Text="El juego guarda dinero y misiones cifrados: aquí no se pueden cambiar, pero sí copiar y volver a una copia. Antes de cada partida se hace una copia automática (se guardan las 20 últimas)."
               TextWrapping="Wrap" Foreground="#8B8EA0" FontSize="12" Margin="0,2,0,12"/>
  </StackPanel>
  <StackPanel DockPanel.Dock="Bottom">
    <TextBlock x:Name="copias" Foreground="#8B8EA0" FontSize="12" Margin="2,10,0,4"/>
    <UniformGrid Columns="3" Margin="-4,2,-4,0">
      $(Boton 'bCopia' '&#xE74E;' 'Hacer copia ahora')
      $(Boton 'bRest' '&#xE777;' 'Restaurar una copia...')
      $(Boton 'bCarpCopias' '&#xE8B7;' 'Carpeta de copias')
    </UniformGrid>
    <TextBlock x:Name="estadoP" Foreground="#22D3EE" FontSize="12" TextWrapping="Wrap" Margin="2,8,0,0"/>
  </StackPanel>
  <ListBox x:Name="listaPartidas" Style="{StaticResource Lista}" ScrollViewer.HorizontalScrollBarVisibility="Disabled"/>
</DockPanel>
"@

# --- Pagina Herramientas
$chipsVer = ''
for ($k = 0; $k -lt $versiones.Count; $k++) {
    $chipsVer += "<RadioButton x:Name=`"ver$k`" Style=`"{StaticResource Chip}`" GroupName=`"ver`" Content=`"$(Texto-Xml $versiones[$k].Titulo)`"/>"
}
$extraHerr = ''
if ($equipo -eq 'mio') {
    $extraHerr = @"
  $(Seccion 'WISKY (EL VODKA DE TU AMIGO)')
  $(Tarjeta-Inicio)
    <StackPanel>
      <TextBlock Text="Cuando te mande su PERFIL-VODKA (un .zip), úsalo aquí: te compilo su WISKY optimizado con su partida y le llega solo como actualización." TextWrapping="Wrap" Margin="0,0,0,10"/>
      <UniformGrid Columns="2" Margin="-4">
        $(Boton 'bAmigoPerfil' '&#xE8E5;' 'Usar su perfil')
        $(Boton 'bAmigoRar' '&#xE7B8;' 'Rehacer y publicar')
      </UniformGrid>
    </StackPanel>
  </Border>
"@
}
$extraHerrAmigo = ''
if ($equipo -eq 'amigo') {
    $extraHerrAmigo = @"
  $(Seccion 'INFORMES A TU COLEGA')
  $(Tarjeta-Inicio)
    <StackPanel>
      $(Interruptor 'chkInformes' 'Enviar un informe al terminar cada partida' 'Resumen de la partida y el log, a su canal de Discord, para que pueda ajustarte WISKY')
      <TextBlock x:Name="infTexto" FontSize="11" Foreground="#8B8EA0" TextWrapping="Wrap" Margin="2,6,0,10"/>
      <UniformGrid Columns="2" Margin="-4">
        $(Boton 'bInfPegar' '&#xE77F;' 'Pegar enlace')
        $(Boton 'bInfEnviar' '&#xE724;' 'Enviar informe ahora')
      </UniformGrid>
    </StackPanel>
  </Border>
"@
}
$pagHerr = @"
<ScrollViewer x:Name="pagHerr" VerticalScrollBarVisibility="Auto" Visibility="Collapsed">
<StackPanel Margin="0,0,10,0">
  <TextBlock Text="Herramientas" FontSize="26" FontWeight="SemiBold" Margin="0,0,0,8"/>
  $(Seccion 'VERSIÓN DE VODKA')
  $(Tarjeta-Inicio)
    <StackPanel>
      <WrapPanel Margin="-3,0">$chipsVer</WrapPanel>
      <TextBlock x:Name="verNota" FontSize="11" Foreground="#8B8EA0" TextWrapping="Wrap" Margin="2,8,0,0"/>
    </StackPanel>
  </Border>
  $(Seccion 'OPTIMIZAR PARA ESTE PC (PERFILADO)')
  $(Tarjeta-Inicio)
    <StackPanel>
      <TextBlock x:Name="perfTexto" TextWrapping="Wrap"/>
      <TextBlock x:Name="perfNota" FontSize="11" Foreground="#8B8EA0" TextWrapping="Wrap" Margin="0,6,0,10"/>
      <UniformGrid Columns="2" Margin="-4">
        $(Boton 'bPerfilar' '&#xE9D9;' 'Empezar el perfilado')
        $(Boton 'bPerfGuia' '&#xE897;' 'Cómo funciona')
      </UniformGrid>
    </StackPanel>
  </Border>
$extraHerr
$extraHerrAmigo
  $(Seccion 'AUTOMÁTICO')
  $(Tarjeta-Inicio)
    <StackPanel>
      $(Interruptor 'chkAuto' 'Ajustar los fps solo' 'Si una partida no aguanta los fps elegidos, la siguiente va con menos')
      $(Interruptor 'chkMedir' 'Partida de medición' 'Mide la gráfica en detalle (más lenta). Solo si te lo pido')
    </StackPanel>
  </Border>
  $(Seccion 'CARPETAS Y ACCESOS')
  $(Tarjeta-Inicio)
    <UniformGrid Columns="2" Margin="-4">
      $(Boton 'bCarpVodka' '&#xE8B7;' "Carpeta de $nombreApp")
      $(Boton 'bCarpJuego' '&#xE7FC;' 'Carpeta del juego')
      $(Boton 'bLogs' '&#xE9F9;' 'Logs de partidas')
      $(Boton 'bAncla' '&#xE718;' 'Barra de tareas y escritorio')
    </UniformGrid>
  </Border>
  $(Seccion 'ACTUALIZACIONES')
  $(Tarjeta-Inicio)
    <Grid>
      <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
      <TextBlock x:Name="actTexto" Text="Tienes VODKA 0.8.1. Mira si ha salido una versión nueva." TextWrapping="Wrap" VerticalAlignment="Center"/>
      $((Boton 'bAct' '&#xE895;' 'Buscar') -replace 'Style=', 'Grid.Column="1" Style=')
    </Grid>
  </Border>
  <TextBlock x:Name="herrEstado" FontSize="11" Foreground="#22D3EE" TextWrapping="Wrap" Margin="4,0,0,8"/>
</StackPanel>
</ScrollViewer>
"@

$pagMods = @"
<ScrollViewer x:Name="pagMods" VerticalScrollBarVisibility="Auto" Visibility="Collapsed">
<StackPanel Margin="0,0,10,0">
  <TextBlock Text="Mods" FontSize="26" FontWeight="SemiBold"/>
  <TextBlock Text="Actívalos, desactívalos o instala nuevos. Los mods pueden cerrar el juego: si da problemas, apaga VISE." Foreground="#8B8EA0" FontSize="12" TextWrapping="Wrap" Margin="0,2,0,8"/>
  $(Seccion 'VISE (CARGADOR DE MODS)')
  $(Tarjeta-Inicio)
    <StackPanel>
      $(Interruptor 'chkVise' 'VISE activado' 'Si lo apagas, el juego arranca sin ningún plugin ni script')
      <TextBlock x:Name="viseTexto" FontSize="11" Foreground="#8B8EA0" TextWrapping="Wrap" Margin="2,6,0,0"/>
    </StackPanel>
  </Border>
  <Grid Margin="4,6,0,6">
    <TextBlock Text="MODS INSTALADOS" FontSize="11" FontWeight="SemiBold" Foreground="#8B8EA0"/>
    <TextBlock x:Name="modsCuenta" FontSize="11" Foreground="#8B8EA0" HorizontalAlignment="Right"/>
  </Grid>
  $(Tarjeta-Inicio)
    <StackPanel x:Name="listaMods"/>
  </Border>
  $(Seccion 'INSTALAR')
  $(Tarjeta-Inicio)
    <StackPanel>
      <TextBlock Text="Elige los archivos del mod: .asi (plugin), .luau (script), .dll (mod nativo) o un .zip/.rar con todo. Se colocan solos en su sitio; si es VISE entero, se instala o actualiza sin tocar tus ajustes." TextWrapping="Wrap" Margin="0,0,0,10"/>
      <UniformGrid Columns="3" Margin="-4">
        $(Boton 'bInstalarMod' '&#xE896;' 'Instalar mod')
        $(Boton 'bCarpMods' '&#xE8B7;' 'Abrir carpeta')
        $(Boton 'bModsAct' '&#xE72C;' 'Actualizar')
      </UniformGrid>
    </StackPanel>
  </Border>
  <TextBlock x:Name="modsEstado" FontSize="11" Foreground="#22D3EE" TextWrapping="Wrap" Margin="4,0,0,8"/>
</StackPanel>
</ScrollViewer>
"@

$cuerpo = @"
<Grid>
  <Grid.ColumnDefinitions><ColumnDefinition Width="220"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
  <Border x:Name="lateral" Background="#12131B" CornerRadius="20,0,0,20" Margin="0,-40,0,0"/>
  <DockPanel Margin="18,-26,14,18">
    <StackPanel DockPanel.Dock="Top" Margin="6,0,0,20" IsHitTestVisible="False">
      <TextBlock Text="$nombreApp" FontSize="34" FontWeight="Black" FontFamily="Segoe UI Variable Display, Segoe UI" Foreground="{StaticResource Acento}"/>
      <TextBlock x:Name="version" FontSize="11" Foreground="#8B8EA0" TextWrapping="Wrap"/>
    </StackPanel>
    <Border DockPanel.Dock="Bottom" CornerRadius="12" Background="#1A1C26" Padding="12,10">
      <StackPanel Orientation="Horizontal">
        <Ellipse x:Name="punto" Width="9" Height="9" Fill="#34D399" Margin="0,0,9,0" VerticalAlignment="Center"/>
        <StackPanel>
          <TextBlock x:Name="pastilla" Text="Listo" FontSize="12" FontWeight="SemiBold"/>
          <TextBlock x:Name="estado" FontSize="10" Foreground="#8B8EA0" TextWrapping="Wrap" MaxWidth="150"/>
        </StackPanel>
      </StackPanel>
    </Border>
    <StackPanel>
      $(Nav 'navJugar' '&#xE768;' 'Jugar')
      $(Nav 'navGraficos' '&#xE790;' 'Gráficos')
      $(Nav 'navStats' '&#xE9D2;' 'Estadísticas')
      $(Nav 'navPartidas' '&#xE74E;' 'Partidas')
      $(Nav 'navMods' '&#xE74C;' 'Mods')
      $(Nav 'navHerr' '&#xE90F;' 'Herramientas')
    </StackPanel>
  </DockPanel>
  <Grid Grid.Column="1" Margin="22,0,14,18">
    $pagJugar
    $pagGraficos
    $pagStats
    $pagPartidas
    $pagMods
    $pagHerr
  </Grid>
</Grid>
"@
