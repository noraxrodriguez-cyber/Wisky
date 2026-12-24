# Lanzador de WISKY, para VODKA (Claude; aspecto nuevo y horas jugadas del 23/12). Portada con la ciudad a la hora que es y paginas:
#   Jugar        horas jugadas, modo, fps, opciones rapidas, la ultima partida y la semana.
#   Graficos     ajustes del juego (data\7952987A\settings.ini) y memoria de texturas (options.ini).
#   Estadisticas horas, rachas, objetivos y cada partida (historial.csv, que se rellena solo con los registros).
#   Partidas     guardados: verlos, copiarlos y volver a una copia.
#   Mods         VISE y los mods instalados.
#   Herramientas actualizaciones, perfilado, version de VODKA, ajuste solo de fps y carpetas.
# Las opciones de cada partida llegan al juego por user.ps1 (variables LANZADOR_*). Lo elegido se guarda en
# lanzador.ini. Se abre con WISKY.exe (anclable a la barra de tareas) o con "Lanzador Vodka.cmd".
# Con LANZADOR_PRUEBA=1 solo construye las ventanas y escribe el resultado en lanzador-prueba.txt (no se ve nada).
# Con LANZADOR_CAPTURA=carpeta guarda ademas una imagen de cada pagina (LANZADOR_HORA pone la hora de la portada).
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase, System.Drawing

$aqui = $PSScriptRoot
$launch = Join-Path $aqui 'bin\launch.ps1'
$logPath = Join-Path $aqui 'logs\play.log'
$logsAnt = Join-Path $aqui 'logs\anteriores'
$cfgPath = Join-Path $aqui 'lanzador.ini'
$savesDir = Join-Path $aqui 'data\7952987A\saves'
$settingsPath = Join-Path $aqui 'data\7952987A\settings.ini'
$optionsPath = Join-Path $aqui 'options.ini'
$copiasDir = Join-Path $aqui 'copias-partidas'
$binDir = Join-Path $aqui 'bin'
$exeJuego = Join-Path $aqui 'bin\vodka.exe'
$exeLanzador = Join-Path $aqui 'WISKY.exe'
$versionVodka = '0.9.0'
$inv = [Globalization.CultureInfo]::InvariantCulture
$prueba = ($env:LANZADOR_PRUEBA -eq '1')
$script:juego = $null
$script:win = $null

# Para que PC es este lanzador: 'mio' (i7-12700KF + RTX 4060 Ti) o 'amigo' (Ryzen 7 2700X + RTX 3060, ver mas abajo).
$equipo = 'mio'
$nombreApp = 'WISKY'
$amigo = ''
$nombrePc = 'tu i7'
$textoMemoria = 'Lo que VODKA reserva en la gráfica para texturas. Auto = el ajuste de VODKA para 8 GB.'
$marcaPerfil = Join-Path $aqui 'bin\pgo-en-curso.txt'
$perfilDir = Join-Path $aqui 'perfil'
$guiaPerfil = @'
Perfilar (PGO) es enseñarle a VODKA qué partes del juego usas de verdad, para que al compilarlo las optimice mejor. No cambia los gráficos: el juego va algo más suelto, sobre todo en la ciudad.

1. Pulsa el botón de perfilar. Se abre una ventana que compila un VODKA perfilador (unos 10 minutos).
2. Cuando ponga LISTO, ve a Jugar y juega 15-20 minutos como siempre: ciudad, a pie y en coche. Irá algo más lento; es normal.
3. Cierra el juego desde su ventana (la X o Alt+F4), no desde el Administrador de tareas.
4. El lanzador te ofrece terminar: otra ventana compila unos 10 minutos y deja puesto el VODKA optimizado.

Si algo sale mal, en Herramientas > Versión puedes volver a "Oficial 0.9.0".
'@

# Modos: fps reales (con Frame Generation salen el doble en pantalla). Medido el 20 y 21/12: 30 clavados.
$modos = @(
    [pscustomobject]@{ Id = 'sin-stream'; Fps = 30; Titulo = 'Normal';             Nota = 'Lo más fluido sin directo'
        Consejo = 'El juego aguanta 30 fps clavados (medido del 20 al 23/12 con la 0.8.1).' },
    [pscustomobject]@{ Id = 'stream';     Fps = 27; Titulo = 'Transmitir';         Nota = 'Deja margen para Discord'
        Consejo = 'En Discord transmite a 720p y 30 fps: así le quitas menos gráfica al juego.' },
    [pscustomobject]@{ Id = 'estable';    Fps = 25; Titulo = 'Máxima estabilidad'; Nota = 'Lo más regular en todas partes'
        Consejo = 'El modo más regular de todos. Va bien también transmitiendo.' },
    [pscustomobject]@{ Id = 'maximo';     Fps = 33; Titulo = 'Máximos fps';        Nota = 'Sin probar todavía'
        Consejo = 'Por encima de 30 aún no está medido: si el resumen dice que no aguanta, vuelve a Normal.' }
)

# Ajustes del juego que se pueden cambiar en "Graficos": clave de settings.ini, titulo, explicacion y opciones
# (valor, texto). La primera seccion de cada grupo abre una tarjeta nueva.
$ajustes = @(
    @{ Grupo = 'Imagen'; Clave = 'upscaler_mode'; Titulo = 'Escalado DLSS'; Desc = 'Cuanto más calidad, más nítido y más trabajo para la gráfica.'
       Op = @(@('quality', 'Calidad'), @('balanced', 'Equilibrado'), @('performance', 'Rendimiento'), @('native', 'Nativo (DLAA)')) },
    @{ Grupo = 'Imagen'; Clave = 'upscaler_sharpening'; Titulo = 'Nitidez'; Desc = 'Afilado después del escalado.'
       Op = @(@('default', 'Auto'), @('off', 'No'), @('0.2', 'Baja'), @('0.4', 'Media'), @('0.6', 'Alta')) },
    @{ Grupo = 'Imagen'; Clave = 'frame_generator'; Titulo = 'Quién genera las imágenes extra'; Desc = 'DLSS se ve mejor en tu RTX 40; FSR es la de AMD.'
       Op = @(@('dlss', 'DLSS'), @('fsr', 'FSR')) },
    @{ Grupo = 'Imagen'; Clave = 'reflex'; Titulo = 'NVIDIA Reflex'; Desc = 'Menos retraso entre el mando y la pantalla.'
       Op = @(@('default', 'Auto'), @('on', 'Sí'), @('boost', 'Boost'), @('off', 'No')) },
    @{ Grupo = 'Calidad'; Clave = 'texture_detail'; Titulo = 'Detalle de texturas'; Desc = 'Bajarlo libera memoria de la gráfica (tienes 8 GB).'
       Op = @(@('default', 'Normal'), @('1 level down', '1 menos'), @('2 levels down', '2 menos')) },
    @{ Grupo = 'Calidad'; Clave = 'motion_blur'; Titulo = 'Desenfoque de movimiento'; Desc = ''
       Op = @(@('default', 'Auto'), @('on', 'Sí'), @('off', 'No')) },
    @{ Grupo = 'Calidad'; Clave = 'film_grain'; Titulo = 'Grano de película'; Desc = ''
       Op = @(@('default', 'Auto'), @('on', 'Sí'), @('off', 'No')) },
    @{ Grupo = 'Calidad'; Clave = 'vignette'; Titulo = 'Viñeta (bordes oscuros)'; Desc = ''
       Op = @(@('default', 'Auto'), @('on', 'Sí'), @('off', 'No')) },
    @{ Grupo = 'Calidad'; Clave = 'lens_flares'; Titulo = 'Destellos de lente'; Desc = ''
       Op = @(@('default', 'Auto'), @('on', 'Sí'), @('off', 'No')) },
    @{ Grupo = 'Cámara'; Clave = 'fov_third_on_foot'; Titulo = 'Campo de visión a pie'; Desc = 'Más grados, ves más a los lados.'
       Op = @(@('default', 'Auto'), @('90', '90°'), @('100', '100°'), @('110', '110°'), @('120', '120°')) },
    @{ Grupo = 'Cámara'; Clave = 'fov_third_vehicle'; Titulo = 'Campo de visión en coche'; Desc = ''
       Op = @(@('default', 'Auto'), @('90', '90°'), @('100', '100°'), @('110', '110°'), @('120', '120°')) },
    @{ Grupo = 'Cámara'; Clave = 'first_person'; Titulo = 'Primera persona'; Desc = ''
       Op = @(@('off', 'No'), @('on', 'Sí')) }
)
$presupuestos = @(@('default', 'Auto'), @('2400', '2,4 GB'), @('2600', '2,6 GB'), @('2800', '2,8 GB'), @('3000', '3 GB'))
$versiones = @(
    [pscustomobject]@{ Archivo = 'vodka.exe.pgo';     Titulo = 'Optimizada para tu PC'; Nota = 'Compilada para tu i7 y perfilada con tu partida (PGO).' },
    [pscustomobject]@{ Archivo = 'vodka.exe.oficial'; Titulo = 'Oficial 0.9.0';         Nota = 'La de la web de VODKA, para cualquier PC.' }
)


# ------------------------------------------------------------------------------------------------ aspecto
# Colores: noche (fondo), panel, linea, crema (texto), malva (texto secundario) y ambar (lo que se pulsa o esta elegido).
# La letra es Barlow (bin\fuentes, licencia OFL); si falta, Segoe UI.
$dirFuentes = Join-Path $binDir 'fuentes'
$fuente = 'Segoe UI Variable Text, Segoe UI'
$fuenteT = 'Segoe UI Variable Display, Segoe UI'
if (Test-Path (Join-Path $dirFuentes 'barlow-400.ttf')) {
    $uriF = ([Uri]("$dirFuentes\")).AbsoluteUri
    $fuente = "$uriF#Barlow, Segoe UI"
    $fuenteT = "$uriF#Barlow Condensed, Segoe UI"
}
$animar = [System.Windows.SystemParameters]::ClientAreaAnimation
$estilos = @'
<ResourceDictionary xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
                    xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml">
  <SolidColorBrush x:Key="Acento" Color="#FFB13D"/>
  <SolidColorBrush x:Key="Tinta" Color="#2B1505"/>
  <SolidColorBrush x:Key="Texto" Color="#FFF3E0"/>
  <SolidColorBrush x:Key="Gris" Color="#B7A7C6"/>
  <SolidColorBrush x:Key="FondoTarjeta" Color="#241B33"/>
  <SolidColorBrush x:Key="Control" Color="#33274A"/>
  <SolidColorBrush x:Key="Borde" Color="#3D2F52"/>
  <Style x:Key="Foco">
    <Setter Property="Control.Template">
      <Setter.Value>
        <ControlTemplate><Rectangle Margin="-2" RadiusX="8" RadiusY="8" Stroke="#FFF3E0" StrokeThickness="2"/></ControlTemplate>
      </Setter.Value>
    </Setter>
  </Style>

  <Style x:Key="Tarjeta" TargetType="RadioButton">
    <Setter Property="Foreground" Value="{StaticResource Texto}"/>
    <Setter Property="Cursor" Value="Hand"/>
    <Setter Property="FocusVisualStyle" Value="{StaticResource Foco}"/>
    <Setter Property="Template">
      <Setter.Value>
        <ControlTemplate TargetType="RadioButton">
          <Border x:Name="b" CornerRadius="8" Background="Transparent" Padding="16,11,12,11" Margin="4">
            <ContentPresenter/>
          </Border>
          <ControlTemplate.Triggers>
            <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Background" Value="#33274A"/></Trigger>
            <Trigger Property="IsChecked" Value="True">
              <Setter TargetName="b" Property="Background" Value="{StaticResource Acento}"/>
              <Setter Property="Foreground" Value="{StaticResource Tinta}"/>
            </Trigger>
          </ControlTemplate.Triggers>
        </ControlTemplate>
      </Setter.Value>
    </Setter>
  </Style>

  <Style x:Key="Interruptor" TargetType="CheckBox">
    <Setter Property="Foreground" Value="{StaticResource Texto}"/>
    <Setter Property="Cursor" Value="Hand"/>
    <Setter Property="Margin" Value="0,6"/>
    <Setter Property="FocusVisualStyle" Value="{StaticResource Foco}"/>
    <Setter Property="Template">
      <Setter.Value>
        <ControlTemplate TargetType="CheckBox">
          <Grid x:Name="g" Background="Transparent">
            <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
            <ContentPresenter VerticalAlignment="Center" Margin="0,0,14,0"/>
            <Border x:Name="pista" Grid.Column="1" Width="40" Height="22" CornerRadius="11" Background="#4A3B61">
              <Ellipse x:Name="bola" Width="16" Height="16" Margin="3,0" Fill="#D9CCE6" HorizontalAlignment="Left"/>
            </Border>
          </Grid>
          <ControlTemplate.Triggers>
            <Trigger Property="IsChecked" Value="True">
              <Setter TargetName="pista" Property="Background" Value="{StaticResource Acento}"/>
              <Setter TargetName="bola" Property="HorizontalAlignment" Value="Right"/>
              <Setter TargetName="bola" Property="Fill" Value="{StaticResource Tinta}"/>
            </Trigger>
            <Trigger Property="IsEnabled" Value="False"><Setter TargetName="g" Property="Opacity" Value="0.5"/></Trigger>
          </ControlTemplate.Triggers>
        </ControlTemplate>
      </Setter.Value>
    </Setter>
  </Style>

  <Style x:Key="Principal" TargetType="Button">
    <Setter Property="Foreground" Value="{StaticResource Tinta}"/>
    <Setter Property="Cursor" Value="Hand"/>
    <Setter Property="FontSize" Value="26"/>
    <Setter Property="FontWeight" Value="Bold"/>
    <Setter Property="FocusVisualStyle" Value="{StaticResource Foco}"/>
    <Setter Property="Template">
      <Setter.Value>
        <ControlTemplate TargetType="Button">
          <Border x:Name="b" CornerRadius="12" Background="{StaticResource Acento}" Height="66">
            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
          </Border>
          <ControlTemplate.Triggers>
            <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Background" Value="#FFC56B"/></Trigger>
            <Trigger Property="IsPressed" Value="True"><Setter TargetName="b" Property="Background" Value="#F09A1F"/></Trigger>
            <Trigger Property="IsEnabled" Value="False">
              <Setter TargetName="b" Property="Background" Value="#4A3B61"/>
              <Setter Property="Foreground" Value="#FFF3E0"/>
            </Trigger>
          </ControlTemplate.Triggers>
        </ControlTemplate>
      </Setter.Value>
    </Setter>
  </Style>

  <Style x:Key="Secundario" TargetType="Button">
    <Setter Property="Foreground" Value="{StaticResource Texto}"/>
    <Setter Property="Cursor" Value="Hand"/>
    <Setter Property="FontSize" Value="14"/>
    <Setter Property="FocusVisualStyle" Value="{StaticResource Foco}"/>
    <Setter Property="Template">
      <Setter.Value>
        <ControlTemplate TargetType="Button">
          <Border x:Name="b" CornerRadius="8" Background="{StaticResource Control}" Padding="14,9" Margin="4">
            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
          </Border>
          <ControlTemplate.Triggers>
            <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Background" Value="#43345F"/></Trigger>
            <Trigger Property="IsPressed" Value="True"><Setter TargetName="b" Property="Background" Value="#2B2040"/></Trigger>
            <Trigger Property="IsEnabled" Value="False"><Setter TargetName="b" Property="Opacity" Value="0.5"/></Trigger>
          </ControlTemplate.Triggers>
        </ControlTemplate>
      </Setter.Value>
    </Setter>
  </Style>

  <Style x:Key="Acepta" TargetType="Button">
    <Setter Property="Foreground" Value="{StaticResource Tinta}"/>
    <Setter Property="Cursor" Value="Hand"/>
    <Setter Property="FontSize" Value="14"/>
    <Setter Property="FocusVisualStyle" Value="{StaticResource Foco}"/>
    <Setter Property="Template">
      <Setter.Value>
        <ControlTemplate TargetType="Button">
          <Border x:Name="b" CornerRadius="8" Background="{StaticResource Acento}" Padding="14,9" Margin="4">
            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
          </Border>
          <ControlTemplate.Triggers>
            <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Background" Value="#FFC56B"/></Trigger>
            <Trigger Property="IsPressed" Value="True"><Setter TargetName="b" Property="Background" Value="#F09A1F"/></Trigger>
            <Trigger Property="IsEnabled" Value="False"><Setter TargetName="b" Property="Opacity" Value="0.5"/></Trigger>
          </ControlTemplate.Triggers>
        </ControlTemplate>
      </Setter.Value>
    </Setter>
  </Style>

  <Style x:Key="Icono" TargetType="Button">
    <Setter Property="Foreground" Value="{StaticResource Texto}"/>
    <Setter Property="Cursor" Value="Hand"/>
    <Setter Property="FontFamily" Value="Segoe Fluent Icons, Segoe MDL2 Assets"/>
    <Setter Property="FontSize" Value="11"/>
    <Setter Property="FocusVisualStyle" Value="{StaticResource Foco}"/>
    <Setter Property="Template">
      <Setter.Value>
        <ControlTemplate TargetType="Button">
          <Border x:Name="b" CornerRadius="6" Background="Transparent" Width="36" Height="32">
            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
          </Border>
          <ControlTemplate.Triggers>
            <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Background" Value="#66332A4A"/></Trigger>
          </ControlTemplate.Triggers>
        </ControlTemplate>
      </Setter.Value>
    </Setter>
  </Style>

  <Style x:Key="Paso" TargetType="Button" BasedOn="{StaticResource Icono}">
    <Setter Property="FontSize" Value="14"/>
    <Setter Property="Template">
      <Setter.Value>
        <ControlTemplate TargetType="Button">
          <Border x:Name="b" CornerRadius="8" Background="{StaticResource Control}" Width="38" Height="38">
            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
          </Border>
          <ControlTemplate.Triggers>
            <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Background" Value="#43345F"/></Trigger>
          </ControlTemplate.Triggers>
        </ControlTemplate>
      </Setter.Value>
    </Setter>
  </Style>

  <Style x:Key="Lista" TargetType="ListBox">
    <Setter Property="Background" Value="{StaticResource FondoTarjeta}"/>
    <Setter Property="Foreground" Value="{StaticResource Texto}"/>
    <Setter Property="BorderThickness" Value="0"/>
    <Setter Property="Padding" Value="6"/>
    <Setter Property="Template">
      <Setter.Value>
        <ControlTemplate TargetType="ListBox">
          <Border CornerRadius="12" Background="{TemplateBinding Background}" Padding="{TemplateBinding Padding}">
            <ScrollViewer Focusable="False"><ItemsPresenter/></ScrollViewer>
          </Border>
        </ControlTemplate>
      </Setter.Value>
    </Setter>
    <Setter Property="ItemContainerStyle">
      <Setter.Value>
        <Style TargetType="ListBoxItem">
          <Setter Property="Foreground" Value="#FFF3E0"/>
          <Setter Property="HorizontalContentAlignment" Value="Stretch"/>
          <Setter Property="Template">
            <Setter.Value>
              <ControlTemplate TargetType="ListBoxItem">
                <Border x:Name="b" CornerRadius="8" Background="Transparent" Padding="8,5"><ContentPresenter/></Border>
                <ControlTemplate.Triggers>
                  <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Background" Value="#2E2340"/></Trigger>
                  <Trigger Property="IsSelected" Value="True"><Setter TargetName="b" Property="Background" Value="#43345F"/></Trigger>
                </ControlTemplate.Triggers>
              </ControlTemplate>
            </Setter.Value>
          </Setter>
        </Style>
      </Setter.Value>
    </Setter>
  </Style>

  <Style x:Key="Chip" TargetType="RadioButton">
    <Setter Property="Foreground" Value="{StaticResource Texto}"/>
    <Setter Property="Cursor" Value="Hand"/>
    <Setter Property="FontSize" Value="14"/>
    <Setter Property="FocusVisualStyle" Value="{StaticResource Foco}"/>
    <Setter Property="Template">
      <Setter.Value>
        <ControlTemplate TargetType="RadioButton">
          <Border x:Name="b" CornerRadius="7" Background="{StaticResource Control}" Padding="13,6" Margin="3">
            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
          </Border>
          <ControlTemplate.Triggers>
            <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Background" Value="#43345F"/></Trigger>
            <Trigger Property="IsChecked" Value="True">
              <Setter TargetName="b" Property="Background" Value="{StaticResource Acento}"/>
              <Setter Property="Foreground" Value="{StaticResource Tinta}"/>
            </Trigger>
            <Trigger Property="IsEnabled" Value="False"><Setter TargetName="b" Property="Opacity" Value="0.5"/></Trigger>
          </ControlTemplate.Triggers>
        </ControlTemplate>
      </Setter.Value>
    </Setter>
  </Style>

  <Style x:Key="Nav" TargetType="RadioButton">
    <Setter Property="Foreground" Value="#E6FFF3E0"/>
    <Setter Property="Cursor" Value="Hand"/>
    <Setter Property="FontSize" Value="16"/>
    <Setter Property="FontWeight" Value="Medium"/>
    <Setter Property="FocusVisualStyle" Value="{StaticResource Foco}"/>
    <Setter Property="Template">
      <Setter.Value>
        <ControlTemplate TargetType="RadioButton">
          <Grid Background="Transparent" Margin="0,0,24,0">
            <ContentPresenter VerticalAlignment="Center" Margin="0,8,0,10"/>
            <Border x:Name="marca" Height="3" CornerRadius="1.5" VerticalAlignment="Bottom" Background="{StaticResource Acento}" Opacity="0"/>
          </Grid>
          <ControlTemplate.Triggers>
            <Trigger Property="IsMouseOver" Value="True"><Setter Property="Foreground" Value="White"/></Trigger>
            <Trigger Property="IsChecked" Value="True">
              <Setter TargetName="marca" Property="Opacity" Value="1"/>
              <Setter Property="Foreground" Value="White"/>
            </Trigger>
          </ControlTemplate.Triggers>
        </ControlTemplate>
      </Setter.Value>
    </Setter>
  </Style>

  <Style TargetType="ToolTip">
    <Setter Property="Background" Value="#33274A"/>
    <Setter Property="Foreground" Value="#FFF3E0"/>
    <Setter Property="BorderBrush" Value="#5A4777"/>
    <Setter Property="Padding" Value="10,6"/>
  </Style>

  <Style TargetType="ScrollBar">
    <Setter Property="Width" Value="8"/>
    <Setter Property="MinWidth" Value="8"/>
    <Setter Property="Template">
      <Setter.Value>
        <ControlTemplate TargetType="ScrollBar">
          <Track x:Name="PART_Track" IsDirectionReversed="True">
            <Track.Thumb>
              <Thumb>
                <Thumb.Template>
                  <ControlTemplate TargetType="Thumb"><Border CornerRadius="4" Background="#5A4777" Margin="1,0"/></ControlTemplate>
                </Thumb.Template>
              </Thumb>
            </Track.Thumb>
          </Track>
        </ControlTemplate>
      </Setter.Value>
    </Setter>
  </Style>
</ResourceDictionary>
'@

# Ventana con el marco comun. $cuerpo es el XAML de dentro; con -Entera ocupa tambien la franja de los botones.
function Nueva-Ventana([string]$titulo, [string]$cuerpo, [int]$ancho, [int]$alto = 0, [switch]$Entera) {
    $tam = if ($alto -gt 0) { 'Height="{0}"' -f $alto } else { 'SizeToContent="Height"' }
    $sitioBarra = if ($Entera) { 'HorizontalAlignment="Right"' } else { '' }
    $margen = if ($Entera) { '0' } else { '0,44,0,0' }
    $recorte = if ($Entera) { "<Grid.Clip><RectangleGeometry Rect=`"0,0,$($ancho - 28),$($alto - 28)`" RadiusX=`"14`" RadiusY=`"14`"/></Grid.Clip>" } else { '' }
    $xaml = @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="$titulo" Width="$ancho" $tam WindowStyle="None" AllowsTransparency="True"
        Background="Transparent" ResizeMode="CanMinimize" WindowStartupLocation="CenterScreen"
        FontFamily="$fuente" FontSize="15" Foreground="#FFF3E0" UseLayoutRounding="True">
  <Window.Resources>$estilos</Window.Resources>
  <Grid Margin="14">
    <Border CornerRadius="14" Background="#1A1426">
      <Border.Effect><DropShadowEffect BlurRadius="18" ShadowDepth="0" Opacity="0.55" Color="Black"/></Border.Effect>
    </Border>
    <Grid x:Name="raiz">
      $recorte
      <Grid Margin="$margen">
        $cuerpo
      </Grid>
      <Grid x:Name="barra" Height="44" VerticalAlignment="Top" Background="Transparent" $sitioBarra>
        <StackPanel Orientation="Horizontal" HorizontalAlignment="Right" Margin="0,8,8,0" VerticalAlignment="Top">
          <Button x:Name="bMin" Style="{StaticResource Icono}" Content="&#xE921;" ToolTip="Minimizar"/>
          <Button x:Name="bCerrarV" Style="{StaticResource Icono}" Content="&#xE8BB;" ToolTip="Cerrar"/>
        </StackPanel>
      </Grid>
    </Grid>
  </Grid>
</Window>
"@
    $w = [Windows.Markup.XamlReader]::Parse($xaml)
    if ($Entera) {
        # En pantallas pequenas (o con el tamano de Windows al 150 %) la ventana entera se encoge hasta caber.
        $zona = [System.Windows.SystemParameters]::WorkArea
        $k = [Math]::Min(1.0, [Math]::Min($zona.Width / $ancho, $zona.Height / $alto))
        if ($k -lt 1 -and -not $env:LANZADOR_CAPTURA) { $w.Width = $ancho * $k; $w.Height = $alto * $k; $w.Content.LayoutTransform = New-Object System.Windows.Media.ScaleTransform($k, $k) }
    }
    $w.FindName('barra').Add_MouseLeftButtonDown({ param($s, $e) try { $script:arrastrar = $s; ([Windows.Window]::GetWindow($s)).DragMove() } catch {} })
    $w.FindName('bMin').Add_Click({ param($s, $e) ([Windows.Window]::GetWindow($s)).WindowState = 'Minimized' })
    $w.FindName('bCerrarV').Add_Click({ param($s, $e) ([Windows.Window]::GetWindow($s)).Close() })
    try {
        $icoWisky = Join-Path $binDir 'wisky.ico'
        if (Test-Path -LiteralPath $icoWisky) {
            # El .ico entero, para que en la barra de tareas salga nitido a cualquier tamano.
            $w.Icon = [System.Windows.Media.Imaging.BitmapFrame]::Create((New-Object Uri $icoWisky), 'None', 'OnLoad')
            return $w
        }
        $ico = [System.Drawing.Icon]::ExtractAssociatedIcon($(if (Test-Path $exeLanzador) { $exeLanzador } else { $exeJuego }))
        $w.Icon = [System.Windows.Interop.Imaging]::CreateBitmapSourceFromHIcon($ico.Handle, [Windows.Int32Rect]::Empty,
            [System.Windows.Media.Imaging.BitmapSizeOptions]::FromEmptyOptions())
    } catch {}
    return $w
}

function Texto-Xml([string]$t) { return ([Security.SecurityElement]::Escape($t) -replace "`r`n", '&#10;' -replace "`n", '&#10;') }

# Mensaje con el mismo aspecto. Con -SiNo devuelve $true si se pulsa "Si".
function Aviso([string]$texto, [string]$tipo = 'Info', [switch]$SiNo) {
    $color = switch ($tipo) { 'Error' { '#FF7A6B' } 'Aviso' { '#FFD166' } default { '#FFB13D' } }
    $botones = if ($SiNo) {
        '<Button x:Name="bNo" Style="{StaticResource Secundario}" Content="Ahora no" MinWidth="120" IsCancel="True"/>' +
        '<Button x:Name="bSi" Style="{StaticResource Acepta}" Content="Sí" MinWidth="120"/>'
    } else { '<Button x:Name="bSi" Style="{StaticResource Acepta}" Content="Vale" MinWidth="120" IsDefault="True"/>' }
    $cuerpo = @"
<StackPanel Margin="28,0,28,24">
  <Border Width="36" Height="4" CornerRadius="2" Background="$color" HorizontalAlignment="Left" Margin="0,0,0,16"/>
  <ScrollViewer MaxHeight="520" VerticalScrollBarVisibility="Auto"><TextBlock Text="$(Texto-Xml $texto)" TextWrapping="Wrap" LineHeight="22"/></ScrollViewer>
  <StackPanel Orientation="Horizontal" HorizontalAlignment="Right" Margin="0,20,-4,0">$botones</StackPanel>
</StackPanel>
"@
    $d = Nueva-Ventana $nombreApp $cuerpo 560
    $script:respuesta = $false
    $d.FindName('bSi').Add_Click({ param($s, $e) $script:respuesta = $true; ([Windows.Window]::GetWindow($s)).Close() })
    if ($SiNo) { $d.FindName('bNo').Add_Click({ param($s, $e) ([Windows.Window]::GetWindow($s)).Close() }) }
    if ($script:win -and $script:win.IsVisible) { $d.Owner = $script:win; $d.WindowStartupLocation = 'CenterOwner' }
    if ($prueba) { return $true }
    [void]$d.ShowDialog()
    return $script:respuesta
}

# El juego es bin\vodka.exe; se mira la ruta porque otro larp puede llamarse igual.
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


# Lee un log de partida de VODKA y devuelve sus numeros (o $null si no hay nada). Solo cuenta desde que se juega.
function Analizar-Log([string]$ruta) {
    if (-not (Test-Path -LiteralPath $ruta)) { return $null }
    $esc = [char]27
    $reT = [regex]'(\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d)(?:\.\d+)?Z'
    $primero = $null; $ultimo = $null; $cap = $null; $enJuego = $false; $generador = $null; $previa = $null
    $fps = New-Object System.Collections.Generic.List[double]
    $p95 = New-Object System.Collections.Generic.List[double]
    $tirones = 0; $gordos = 0; $peor = 0; $errores = 0
    $fs = New-Object System.IO.FileStream($ruta, [System.IO.FileMode]::Open, [System.IO.FileAccess]::Read, [System.IO.FileShare]::ReadWrite)
    $sr = New-Object System.IO.StreamReader($fs)
    try {
        while ($null -ne ($raw = $sr.ReadLine())) {
            if (-not $primero) { $m = $reT.Match($raw); if ($m.Success) { $primero = $m.Groups[1].Value } }
            if ($raw.Length -gt 20) { $previa = $raw; if ($raw.Contains('Z')) { $conHora = $raw } }
            # Casi todas las lineas no interesan: se descartan antes de limpiar los colores.
            if (-not ($raw.Contains(' fps, ') -or $raw.Contains('ERROR') -or $raw.Contains('hitch: ') -or $raw.Contains('times between') -or $raw.Contains('LARP_FRAME_RATE') -or $raw.Contains('frame generation: '))) { continue }
            $m = $reT.Match($raw); if ($m.Success) { $ultimo = $m.Groups[1].Value }
            $l = $raw -replace "$esc\[[0-9;]*m", ''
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
    if ($conHora) { $m = $reT.Match($conHora); if ($m.Success -and $m.Groups[1].Value -gt "$ultimo") { $ultimo = $m.Groups[1].Value } }
    if (-not $ultimo) { $ultimo = $primero }
    $estilo = [Globalization.DateTimeStyles]'AssumeUniversal, AdjustToUniversal'
    $ini = [datetime]::ParseExact($primero, "yyyy-MM-dd'T'HH:mm:ss", $inv, $estilo).ToLocalTime()
    $fin = [datetime]::ParseExact($ultimo, "yyyy-MM-dd'T'HH:mm:ss", $inv, $estilo).ToLocalTime()
    $media = $null; $alLimite = $null; $serie = @()
    if ($fps.Count -gt 0) {
        $media = ($fps | Measure-Object -Average).Average
        if ($cap) { $alLimite = @($fps | Where-Object { $_ -ge $cap - 0.3 }).Count / $fps.Count }
        # 80 puntos para la grafica: el peor de cada tramo, para que se vean los bajones.
        $paso = [Math]::Max(1, [int][Math]::Ceiling($fps.Count / 80))
        for ($i = 0; $i -lt $fps.Count; $i += $paso) { $serie += ($fps.GetRange($i, [Math]::Min($paso, $fps.Count - $i)) | Measure-Object -Minimum).Minimum }
    }
    return [pscustomobject]@{
        Inicio = $ini; Fin = $fin; Minutos = [int][Math]::Floor(($fin - $ini).TotalMinutes); Seg = [int]($fin - $ini).TotalSeconds
        Media = $media; Cap = $cap; AlLimite = $alLimite; Muestras = $fps.Count; Serie = $serie
        P95 = $(if ($p95.Count -gt 0) { Mediana $p95 } else { $null })
        Tirones = $tirones; Gordos = $gordos; Peor = $peor; Errores = $errores; Generador = $generador
        Log = (Get-Item -LiteralPath $ruta).LastWriteTimeUtc.ToString('yyyyMMddHHmmss')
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
    $null = New-Item -ItemType Directory -Force (Split-Path $ruta)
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

# ------------------------------------------------------------------------------- horas jugadas (historial.csv)
# Una linea por partida. Se importan los logs que haya (play.log y logs\anteriores) y desde ahi se apunta cada partida al
# acabar, asi que las horas se conservan aunque los logs viejos se borren. "log" es la hora del archivo: evita repetir.
$historialPath = Join-Path $aqui 'historial.csv'
$camposHist = 'inicio', 'seg', 'media', 'cap', 'limite', 'p95', 'tirones', 'gordos', 'peor', 'generador', 'errores', 'log'
$script:historial = @()

function Num-Inv($t) { if ("$t" -eq '') { return $null } return [double]::Parse("$t", $inv) }
function Txt-Inv($n) { if ($null -eq $n) { return '' } return ([double]$n).ToString('0.####', $inv) }
function Clave-Log([string]$f) { return (Get-Item -LiteralPath $f).LastWriteTimeUtc.ToString('yyyyMMddHHmmss') }

function Leer-Historial {
    $lista = New-Object System.Collections.Generic.List[object]
    if (Test-Path -LiteralPath $historialPath) {
        foreach ($l in @(Import-Csv -LiteralPath $historialPath -Encoding UTF8)) {
            try {
                $ini = [datetime]::ParseExact($l.inicio, 'yyyy-MM-dd HH:mm:ss', $inv); $seg = [int]$l.seg
                $lista.Add([pscustomobject]@{ Inicio = $ini; Fin = $ini.AddSeconds($seg); Seg = $seg; Minutos = [int][Math]::Floor($seg / 60)
                    Media = (Num-Inv $l.media); Cap = (Num-Inv $l.cap); AlLimite = (Num-Inv $l.limite); P95 = (Num-Inv $l.p95)
                    Tirones = [int]$l.tirones; Gordos = [int]$l.gordos; Peor = (Num-Inv $l.peor); Generador = $l.generador; Errores = [int]$l.errores; Log = $l.log })
            } catch {}
        }
    }
    $script:historial = @($lista | Sort-Object Inicio -Descending)
}

function Guardar-Historial {
    $filas = @($script:historial | Sort-Object Inicio | ForEach-Object {
        [pscustomobject][ordered]@{ inicio = $_.Inicio.ToString('yyyy-MM-dd HH:mm:ss', $inv); seg = $_.Seg; media = (Txt-Inv $_.Media); cap = (Txt-Inv $_.Cap)
            limite = (Txt-Inv $_.AlLimite); p95 = (Txt-Inv $_.P95); tirones = $_.Tirones; gordos = $_.Gordos; peor = (Txt-Inv $_.Peor)
            generador = $_.Generador; errores = $_.Errores; log = $_.Log } })
    if ($filas.Count -eq 0) { return }
    $tmp = "$historialPath.nuevo"
    $filas | Export-Csv -LiteralPath $tmp -NoTypeInformation -Encoding UTF8
    Move-Item -LiteralPath $tmp -Destination $historialPath -Force
}

# Anade partidas ya analizadas. La misma partida (empieza a la vez) se queda con la version mas larga.
function Apuntar-Partidas($nuevas) {
    $cambio = $false
    foreach ($a in @($nuevas)) {
        if (-not $a -or $a.Seg -lt 60) { continue }
        $igual = @($script:historial | Where-Object { [Math]::Abs(($_.Inicio - $a.Inicio).TotalSeconds) -lt 5 }) | Select-Object -First 1
        if ($igual) {
            if ($igual.Seg -ge $a.Seg -and $igual.Log -eq $a.Log) { continue }
            if ($igual.Seg -gt $a.Seg) { continue }
            $script:historial = @($script:historial | Where-Object { $_ -ne $igual })
        }
        $script:historial = @(@($script:historial) + $a | Sort-Object Inicio -Descending); $cambio = $true
    }
    if ($cambio) { Guardar-Historial }
}

function Logs-Sin-Apuntar {
    $ya = @{}; foreach ($h in $script:historial) { $ya["$($h.Log)"] = 1 }
    $logs = @()
    if ((Test-Path -LiteralPath $logPath) -and -not (Juego-Abierto)) { $logs += $logPath }
    if (Test-Path -LiteralPath $logsAnt) { $logs += @(Get-ChildItem -LiteralPath $logsAnt -Filter 'play-*.log' | ForEach-Object FullName) }
    return @($logs | Where-Object { -not $ya.ContainsKey((Clave-Log $_)) })
}

# Segundos jugados entre dos momentos. Una partida que pasa de medianoche se reparte entre los dos dias.
function Seg-Entre([datetime]$desde, [datetime]$hasta) {
    $s = 0.0
    foreach ($h in $script:historial) {
        $a = $(if ($h.Inicio -gt $desde) { $h.Inicio } else { $desde }); $b = $(if ($h.Fin -lt $hasta) { $h.Fin } else { $hasta })
        if ($b -gt $a) { $s += ($b - $a).TotalSeconds }
    }
    return [long][Math]::Round($s)
}

function Rachas {
    # Dias en los que se jugo al menos un minuto.
    $dias = @($script:historial | ForEach-Object { for ($d = $_.Inicio.Date; $d -le $_.Fin.Date; $d = $d.AddDays(1)) { $d } } | Sort-Object -Unique | Where-Object { (Seg-Dia $_) -ge 60 })
    $mejor = 0; $va = 0; $antes = $null
    foreach ($d in $dias) {
        $va = $(if ($antes -and ($d - $antes).Days -eq 1) { $va + 1 } else { 1 })
        if ($va -gt $mejor) { $mejor = $va }
        $antes = $d
    }
    # La racha sigue viva si jugaste hoy o ayer.
    $ahora = $(if ($antes -and ((Get-Date).Date - $antes).Days -le 1) { $va } else { 0 })
    return [pscustomobject]@{ Ahora = $ahora; Mejor = $mejor; Dias = $dias.Count }
}

function Totales {
    $h = $script:historial; $hoy = (Get-Date).Date
    $lunes = $hoy.AddDays(-((([int]$hoy.DayOfWeek) + 6) % 7))
    $suma = { param($l) [long](@($l) | Measure-Object -Property Seg -Sum).Sum }
    $r = Rachas
    return [pscustomobject]@{
        Total = & $suma $h; Partidas = $h.Count
        Hoy = Seg-Dia $hoy
        Semana = Seg-Entre $lunes $lunes.AddDays(7)
        Larga = [long](@($h) | Measure-Object -Property Seg -Maximum).Maximum
        Racha = $r.Ahora; MejorRacha = $r.Mejor; Dias = $r.Dias; Lunes = $lunes
        Desde = $(if ($h.Count) { $h[-1].Inicio } else { $null })
    }
}
function Seg-Dia([datetime]$d) { return Seg-Entre $d.Date $d.Date.AddDays(1) }

function Duracion([long]$s) {
    $h = [long][Math]::Floor($s / 3600); $m = [long][Math]::Floor(($s % 3600) / 60)
    if ($h -eq 0) { return "$m min" }
    if ($m -eq 0) { return "$h h" }
    return "$h h $m min"
}

# Objetivos: nombre, que hay que hacer, lo que llevas y lo que hace falta.
function Objetivos {
    $t = Totales; $h = $script:historial
    $hay = { param($c) $(if (@($h | Where-Object $c).Count) { 1 } else { 0 }) }
    $horas = $t.Total / 3600.0
    $o = @(
        @('Recién llegado', 'Juega tu primera hora', $horas, 1, 'h'),
        @('Vecino del barrio', 'Llega a 10 horas', $horas, 10, 'h'),
        @('Te conocen todos', 'Llega a 50 horas', $horas, 50, 'h'),
        @('La ciudad es tuya', 'Llega a 100 horas', $horas, 100, 'h'),
        @('Tres seguidos', 'Juega 3 días seguidos', $t.MejorRacha, 3, 'días'),
        @('Semana completa', 'Juega 7 días seguidos', $t.MejorRacha, 7, 'días'),
        @('Asiduo', 'Juega 50 partidas', $t.Partidas, 50, 'partidas'),
        @('Ave nocturna', 'Empieza una partida entre las 2 y las 6', (& $hay { $_.Inicio.Hour -ge 2 -and $_.Inicio.Hour -lt 6 }), 1, ''),
        @('Con el sol', 'Empieza una partida entre las 6 y las 9', (& $hay { $_.Inicio.Hour -ge 6 -and $_.Inicio.Hour -lt 9 }), 1, ''),
        @('Viaje largo', 'Juega 2 horas en una partida', ($t.Larga / 3600.0), 2, 'h'),
        @('Como la seda', 'Media hora sin un solo tirón', (& $hay { $_.Seg -ge 1800 -and $_.Tirones -eq 0 -and $null -ne $_.Media }), 1, ''),
        @('Clavado', 'Media hora con los fps clavados', (& $hay { $_.Seg -ge 1800 -and $_.AlLimite -ge 0.98 }), 1, '')
    )
    foreach ($x in $o) {
        $p = [Math]::Min(1.0, [double]$x[2] / $x[3])
        [pscustomobject]@{ Nombre = $x[0]; Que = $x[1]; Hecho = ($p -ge 1); Parte = $p; Meta = $x[3]
            Lleva = $(if ($p -ge 1) { 'Conseguido' } elseif ($x[4]) { '{0:0.#} de {1} {2}' -f ([Math]::Floor([double]$x[2] * 10) / 10), $x[3], $x[4] } else { 'Pendiente' }) }
    }
}

# ------------------------------------------------------------------------------------------------ la ciudad de la portada
# Dibujo propio (vectores): costa, ciudad y puente que cambian con la hora de verdad. Amanece y anochece cuando toca segun
# la fecha (a la latitud de Espana), de noche se encienden las ventanas y pasa algun coche por el puente.
function Mezcla([string]$a, [string]$b, [double]$t) {
    $r = '#'
    foreach ($i in 1, 3, 5) {
        $x = [Convert]::ToInt32($a.Substring($i, 2), 16); $y = [Convert]::ToInt32($b.Substring($i, 2), 16)
        $r += ([int][Math]::Round($x + ($y - $x) * $t)).ToString('X2')
    }
    return $r
}
function N([double]$x) { return $x.ToString('0.#', $inv) }

function Horas-Sol([datetime]$d) {
    $dec = -23.44 * [Math]::Cos(2 * [Math]::PI * ($d.DayOfYear + 10) / 365) * [Math]::PI / 180
    $medio = [Math]::Acos(-[Math]::Tan(40 * [Math]::PI / 180) * [Math]::Tan($dec)) * 12 / [Math]::PI
    $cenit = 13.25 + $(if ($d.IsDaylightSavingTime()) { 1 } else { 0 })
    return @(($cenit - $medio), ($cenit + $medio))
}

function Escena-Xaml([double]$hora, [int]$W = 1112, [int]$H = 330) {
    $sol = Horas-Sol (Get-Date); $sale = $sol[0]; $pone = $sol[1]
    #          hora           cielo arriba, medio, horizonte  mar arriba, mar abajo  lejos     cerca     luz (noche 1, dia 0)
    $noche = @('#0A0E2A', '#1D1B4C', '#46306E', '#2A2558', '#0D0F2B', '#211C48', '#0E0B22', 1.0)
    $alba  = @('#2B2A68', '#B4587F', '#FFB581', '#C9788A', '#33295C', '#6A4676', '#2A1C3F', 0.55)
    $dia   = @('#2E79BE', '#7FBCE0', '#DCEFF0', '#5FA9C9', '#2B6C96', '#7E9FBB', '#33566F', 0.0)
    $ocaso = @('#3B1F63', '#D44A6C', '#FFA24F', '#E0705F', '#3A1E50', '#7B2F5E', '#2A1238', 0.75)
    $claves = @(@(0.0, $noche), @(($sale - 1.1), $noche), @($sale, $alba), @(($sale + 1.8), $dia), @(($pone - 1.9), $dia), @(($pone - 0.1), $ocaso), @(($pone + 1.2), $noche), @(24.0, $noche))
    for ($i = 0; $i -lt $claves.Count - 1; $i++) { if ($hora -ge $claves[$i][0] -and $hora -le $claves[$i + 1][0]) { break } }
    $ta = ($hora - $claves[$i][0]) / [Math]::Max(0.01, $claves[$i + 1][0] - $claves[$i][0])
    $col = for ($k = 0; $k -lt 7; $k++) { Mezcla $claves[$i][1][$k] $claves[$i + 1][1][$k] $ta }
    $osc = $claves[$i][1][7] + ($claves[$i + 1][1][7] - $claves[$i][1][7]) * $ta
    $hz = 236
    $s = New-Object System.Text.StringBuilder
    [void]$s.Append("<Canvas xmlns=`"http://schemas.microsoft.com/winfx/2006/xaml/presentation`" xmlns:x=`"http://schemas.microsoft.com/winfx/2006/xaml`" Width=`"$W`" Height=`"$H`" ClipToBounds=`"True`" IsHitTestVisible=`"False`">")
    [void]$s.Append("<Rectangle Width=`"$W`" Height=`"$hz`"><Rectangle.Fill><LinearGradientBrush StartPoint=`"0,0`" EndPoint=`"0,1`"><GradientStop Color=`"$($col[0])`" Offset=`"0`"/><GradientStop Color=`"$($col[1])`" Offset=`"0.62`"/><GradientStop Color=`"$($col[2])`" Offset=`"1`"/></LinearGradientBrush></Rectangle.Fill></Rectangle>")
    $script:semilla = 7
    $azar = { $script:semilla = ($script:semilla * 16807L) % 2147483647L; $script:semilla / 2147483647.0 }
    # Estrellas
    if ($osc -gt 0.6) {
        $g = ''
        for ($i = 0; $i -lt 110; $i++) { $x = (& $azar) * $W; $y = [Math]::Pow((& $azar), 1.5) * 170; $r = 0.5 + (& $azar) * 0.8; $g += "M$(N $x),$(N ($y - $r)) a$(N $r),$(N $r) 0 1 0 0.01,0 z " }
        [void]$s.Append("<Path Fill=`"#FFF3E0`" Opacity=`"$((($osc - 0.6) * 2).ToString('0.##', $inv))`" Data=`"$g`"/>")
    }
    $script:semilla = 4242
    # Sol o luna, con su brillo
    $esDia = ($hora -ge $sale - 0.3 -and $hora -le $pone + 0.3)
    if ($esDia) { $f = ($hora - $sale) / ($pone - $sale); $ax = 250 + $f * 560; $ay = $hz + 6 - [Math]::Sin([Math]::Max(0.0, [Math]::Min(1.0, $f)) * [Math]::PI) * 190; if ($f -lt 0 -or $f -gt 1) { $ay = $hz + 26 } }
    else { $des = $(if ($hora -gt 12) { $hora - $pone } else { $hora + 24 - $pone }); $f = $des / (24 - $pone + $sale); $ax = 330 + $f * 420; $ay = 150 - [Math]::Sin($f * [Math]::PI) * 80 }
    $bajo = [Math]::Max(0.0, 1 - ($hz - $ay) / 120)
    $cSol = $(if ($esDia) { Mezcla '#FFF6D8' '#FFD27A' ([Math]::Min(1.0, $bajo)) } else { '#F4EBDD' })
    $rSol = $(if ($esDia) { 26 + 20 * [Math]::Min(1.0, $bajo) } else { 15 })
    $rb = $rSol * $(if ($esDia) { 6 } else { 5 })
    [void]$s.Append("<Ellipse Canvas.Left=`"$(N ($ax - $rb))`" Canvas.Top=`"$(N ($ay - $rb))`" Width=`"$(N (2 * $rb))`" Height=`"$(N (2 * $rb))`"><Ellipse.Fill><RadialGradientBrush><GradientStop Color=`"$($cSol -replace '#', '#88')`" Offset=`"0`"/><GradientStop Color=`"$($cSol -replace '#', '#00')`" Offset=`"1`"/></RadialGradientBrush></Ellipse.Fill></Ellipse>")
    if ($esDia) { [void]$s.Append("<Ellipse Canvas.Left=`"$(N ($ax - $rSol))`" Canvas.Top=`"$(N ($ay - $rSol))`" Width=`"$(N (2 * $rSol))`" Height=`"$(N (2 * $rSol))`" Fill=`"$cSol`"/>") }
    else { [void]$s.Append("<Path Fill=`"$cSol`" Data=`"M$(N ($ax + 6)),$(N ($ay - 14)) A15,15 0 1 0 $(N ($ax + 14)),$(N ($ay + 6)) A12.5,12.5 0 0 1 $(N ($ax + 6)),$(N ($ay - 14)) z`"/>") }
    # Dos hileras de edificios: el centro queda hacia la derecha y la izquierda, baja, para que se lea el texto.
    foreach ($fila in 0, 1) {
        $g = ''; $v = ''; $x = $(if ($fila) { 455.0 } else { 300.0 })
        while ($x -lt $W + 10) {
            $an = 16 + (& $azar) * $(if ($fila) { 30 } else { 24 })
            $c = [Math]::Exp(-[Math]::Pow(($x - 735) / 190, 2))
            $al = $(if ($fila) { 10 + (& $azar) * 34 + $c * (22 + (& $azar) * 62) } else { 14 + (& $azar) * 30 + $c * (48 + (& $azar) * 92) })
            $y = $hz - $al
            $g += "M$(N $x),$hz V$(N $y) h$(N $an) V$hz z "
            $rem = & $azar
            if ($al -gt 60 -and $rem -gt 0.62) { $g += "M$(N ($x + $an / 2 - 0.8)),$(N $y) v-$(N (10 + $rem * 14)) h1.6 V$(N $y) z " }
            elseif ($al -gt 45 -and $rem -lt 0.35) { $g += "M$(N ($x + 3)),$(N $y) L$(N ($x + $an / 2)),$(N ($y - 9)) L$(N ($x + $an - 3)),$(N $y) z " }
            for ($vy = $y + 6; $vy -lt $hz - 6; $vy += 7) { for ($vx = $x + 3.5; $vx -lt $x + $an - 4; $vx += 5.5) { if ((& $azar) -gt $(if ($fila) { 0.62 } else { 0.7 })) { $v += "M$(N $vx),$(N $vy) h2.4 v3 h-2.4 z " } } }
            $x += $an + $(if ((& $azar) -gt 0.7) { 3 + (& $azar) * 8 } else { 0.6 })
        }
        [void]$s.Append("<Path Fill=`"$($col[5 + $fila])`" Data=`"$g`"/>")
        if ($osc -gt 0.35 -and $v) { [void]$s.Append("<Path Fill=`"$(if ($fila) { '#FFC96B' } else { '#FFB07A' })`" Opacity=`"$([Math]::Min(0.95, ($osc - 0.35) * 1.5).ToString('0.##', $inv))`" Data=`"$v`"/>") }
    }
    # Mar con el reflejo del sol
    [void]$s.Append("<Rectangle Canvas.Top=`"$hz`" Width=`"$W`" Height=`"$($H - $hz)`"><Rectangle.Fill><LinearGradientBrush StartPoint=`"0,0`" EndPoint=`"0,1`"><GradientStop Color=`"$($col[3])`" Offset=`"0`"/><GradientStop Color=`"$($col[4])`" Offset=`"1`"/></LinearGradientBrush></Rectangle.Fill></Rectangle>")
    $g = ''
    for ($k = 0; $k -lt 15; $k++) { $y = $hz + 3 + $k * $k * 0.42; $l = (10 + $k * 5.5) * (0.55 + (& $azar) * 0.8); $dx = ((& $azar) - 0.5) * (4 + $k * 3); $g += "M$(N ($ax + $dx - $l / 2)),$(N $y) h$(N $l) v$(N (1 + $k * 0.12)) h-$(N $l) z " }
    [void]$s.Append("<Path Fill=`"$cSol`" Opacity=`"$(if ($esDia) { '0.55' } else { '0.28' })`" Data=`"$g`"/>")
    if ($osc -gt 0.5) {
        $g = ''
        for ($k = 0; $k -lt 46; $k++) { $x = 480 + (& $azar) * 560; $y = $hz + 3 + (& $azar) * 34; $l = 3 + (& $azar) * 13; $g += "M$(N $x),$(N $y) h$(N $l) v1.1 h-$(N $l) z " }
        [void]$s.Append("<Path Fill=`"#FFC96B`" Opacity=`"$((($osc - 0.4) * 0.65).ToString('0.##', $inv))`" Data=`"$g`"/>")
    }
    # Puente hasta la ciudad
    $g = "M0,222 L470,229 V232.5 L0,227 z "
    for ($x = 26; $x -lt 470; $x += 44) { $g += "M$x,$(N (225 + $x * 0.013)) h4 V$(N ($hz + 5 - $x * 0.008)) h-4 z " }
    [void]$s.Append("<Path Fill=`"$($col[6])`" Data=`"$g`"/>")
    if ($osc -gt 0.35) { $g = ''; for ($x = 14; $x -lt 465; $x += 33) { $y = 217 + $x * 0.0149; $g += "M$x,$(N $y) h1.2 v5 h-1.2 z M$(N ($x - 0.8)),$(N ($y - 1.4)) h2.8 v1.8 h-2.8 z " }; [void]$s.Append("<Path Fill=`"#FFD995`" Opacity=`"0.8`" Data=`"$g`"/>") }
    [void]$s.Append("<Canvas x:Name=`"coche`" Canvas.Left=`"120`" Canvas.Top=`"0`"><Path Fill=`"$(if ($osc -gt 0.35) { '#FFF6D8' } else { '#FFF3E0' })`" Data=`"M0,221.4 h6 v1.8 h-6 z`"/><Path Fill=`"#FF6B5E`" Data=`"M-3,221.4 h2.4 v1.8 h-2.4 z`"/></Canvas>")
    # Palmeras en primer plano
    $palma = { param($bx, $by, $alto, $incl, $esc)
        $tx = $bx + $incl; $ty = $by - $alto
        $q = "M$(N ($bx - 4 * $esc)),$(N $by) Q$(N ($bx + $incl * 0.1)),$(N ($by - $alto * 0.55)) $(N ($tx - 1.5 * $esc)),$(N $ty) h$(N (3 * $esc)) Q$(N ($bx + $incl * 0.1 + 6 * $esc)),$(N ($by - $alto * 0.5)) $(N ($bx + 5 * $esc)),$(N $by) z "
        foreach ($h in @(-172, 50), @(-150, 56), @(-122, 50), @(-95, 40), @(-62, 50), @(-32, 56), @(-8, 52), @(165, 40), @(18, 40)) {
            $a = $h[0] * [Math]::PI / 180; $l = $h[1] * $esc
            $ex = $tx + [Math]::Cos($a) * $l; $ey = $ty + [Math]::Sin($a) * $l * 0.72 + $l * 0.34
            $mx = $tx + [Math]::Cos($a) * $l * 0.52; $my = $ty + [Math]::Sin($a) * $l * 0.72 - $l * 0.12
            $q += "M$(N $tx),$(N $ty) Q$(N $mx),$(N ($my - 5 * $esc)) $(N $ex),$(N $ey) Q$(N $mx),$(N ($my + 9 * $esc)) $(N $tx),$(N ($ty + 2)) z "
        }
        return $q
    }
    $pal = Mezcla $col[6] '#0B0714' 0.45
    [void]$s.Append("<Path Fill=`"$pal`" Data=`"$(& $palma 1066 $H 214 -26 1.35)`"/><Path Fill=`"$pal`" Data=`"$(& $palma 1010 $H 150 18 1.0)`"/><Path Fill=`"$pal`" Data=`"M930,$H Q1020,$($H - 26) 1112,$($H - 20) V$H z`"/>")
    [void]$s.Append('</Canvas>')
    return $s.ToString()
}

function Hora-Escena {
    $h = 0.0
    if ($env:LANZADOR_HORA -and [double]::TryParse($env:LANZADOR_HORA, 'Float', $inv, [ref]$h)) { return $h }
    return (Get-Date).TimeOfDay.TotalHours
}
function Pintar-Escena {
    $e = [Windows.Markup.XamlReader]::Parse((Escena-Xaml (Hora-Escena)))
    $script:c.escena.Child = $e
    $script:coche = $e.FindName('coche')
    if (-not $prueba -and $script:win.IsActive) { Mover-Coche $true }
}
# Un coche cruza el puente. Con las animaciones de Windows quitadas, o sin la ventana delante, se queda quieto.
function Mover-Coche([bool]$anda) {
    if (-not $script:coche) { return }
    foreach ($m in @([System.Windows.Controls.Canvas]::LeftProperty, -12, 468), @([System.Windows.Controls.Canvas]::TopProperty, -1.6, 5.4)) {
        $a = $null
        if ($anda -and $animar) {
            $a = New-Object System.Windows.Media.Animation.DoubleAnimation([double]$m[1], [double]$m[2], [Windows.Duration][TimeSpan]::FromSeconds(26))
            $a.RepeatBehavior = [System.Windows.Media.Animation.RepeatBehavior]::Forever
            [System.Windows.Media.Animation.Timeline]::SetDesiredFrameRate($a, 20)
        }
        $script:coche.BeginAnimation($m[0], $a)
    }
}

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
            Detalle = ('{0}, {1:d \d\e MMMM} a las {1:H:mm}, ranura {2}' -f $tipo, $fecha, [int]$c.Name.Substring(4, 4)) })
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
  <TextBlock Text="¿A qué copia quieres volver?" FontSize="19" FontWeight="SemiBold" Margin="0,0,0,12"/>
  <ListBox x:Name="lista" Style="{StaticResource Lista}" Height="260"/>
  <StackPanel Orientation="Horizontal" HorizontalAlignment="Right" Margin="0,14,0,0">
    <Button x:Name="bNo" Style="{StaticResource Secundario}" Content="Cancelar" Width="120"/>
    <Button x:Name="bSi" Style="{StaticResource Acepta}" Content="Volver a esta" MinWidth="140"/>
  </StackPanel>
</StackPanel>
'@
    $d = Nueva-Ventana 'Elegir copia' $cuerpo 540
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

function Crear-Accesos {
    $destino = if (Test-Path $exeLanzador) { $exeLanzador } else { $null }
    $sh = New-Object -ComObject WScript.Shell
    $sitios = @((Join-Path ([Environment]::GetFolderPath('Desktop')) "$nombreApp.lnk"),
                (Join-Path ([Environment]::GetFolderPath('Programs')) "$nombreApp.lnk"))
    foreach ($lnk in $sitios) {
        $s = $sh.CreateShortcut($lnk)
        if ($destino) { $s.TargetPath = $destino; $s.Arguments = '' }
        else {
            $s.TargetPath = Join-Path $env:SystemRoot 'System32\conhost.exe'
            $s.Arguments = "--headless powershell.exe -NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`""
        }
        $s.WorkingDirectory = $aqui
        $s.IconLocation = $(if ($destino) { $destino } else { $exeJuego }) + ',0'
        $s.Description = "Lanzador de $nombreApp"
        $s.Save()
    }
    $viejo = Join-Path ([Environment]::GetFolderPath('Desktop')) 'Vodka.lnk'
    if ((Test-Path $viejo) -and ($viejo -cne $sitios[0])) { Remove-Item $viejo -ErrorAction SilentlyContinue }
    # Fuera los accesos con nombres de antes que llevan a este mismo lanzador.
    foreach ($n in @('VODKA', 'WISKY') | Where-Object { $_ -ne $nombreApp }) {
        foreach ($d in @([Environment]::GetFolderPath('Desktop'), [Environment]::GetFolderPath('Programs'))) {
            $v = Join-Path $d "$n.lnk"
            try { if ((Test-Path -LiteralPath $v) -and ($sh.CreateShortcut($v).WorkingDirectory -eq $aqui)) { Remove-Item -LiteralPath $v -Force } } catch {}
        }
    }
}

# Restos con el nombre viejo (VODKA) de este mismo lanzador: los accesos del escritorio y del menu Inicio pasan a WISKY,
# el icono anclado en la barra de tareas se redirige a WISKY.exe, y se borran VODKA.exe y lo que sobre de la version anterior.
function Migrar-Nombre {
    $viejoExe = Join-Path $aqui 'VODKA.exe'
    if (Test-Path -LiteralPath $exeLanzador) {
        $sh = New-Object -ComObject WScript.Shell
        $rehacer = $false
        foreach ($d in @([Environment]::GetFolderPath('Desktop'), [Environment]::GetFolderPath('Programs'))) {
            foreach ($n in 'VODKA', 'WISKY', $nombreApp) {
                try {
                    $p = Join-Path $d "$n.lnk"
                    if (Test-Path -LiteralPath $p) {
                        $s = $sh.CreateShortcut($p)
                        if ($s.WorkingDirectory -eq $aqui -and ($s.TargetPath -ne $exeLanzador -or $n -ne $nombreApp)) { $rehacer = $true }
                    }
                } catch {}
            }
        }
        if ($rehacer) { try { Crear-Accesos } catch {} }
        try {
            $fijados = Join-Path $env:APPDATA 'Microsoft\Internet Explorer\Quick Launch\User Pinned\TaskBar'
            foreach ($f in @(Get-ChildItem -LiteralPath $fijados -Filter *.lnk -ErrorAction SilentlyContinue)) {
                $s = $sh.CreateShortcut($f.FullName)
                if ($s.TargetPath -eq $viejoExe) {
                    $s.TargetPath = $exeLanzador; $s.WorkingDirectory = $aqui; $s.IconLocation = "$exeLanzador,0"; $s.Description = $nombreApp; $s.Save()
                }
            }
        } catch {}
        try { if (Test-Path -LiteralPath $viejoExe) { Remove-Item -LiteralPath $viejoExe -Force -ErrorAction Stop } } catch {}
    }
    # bin\limpiar.txt lo trae un paquete cuando archivos de bin\ de la version anterior ya no valen (solo nombres sueltos de vodka.exe.*).
    $lista = Join-Path $binDir 'limpiar.txt'
    if ((Test-Path -LiteralPath $lista) -and -not (Test-Path $marcaPerfil)) {
        try {
            foreach ($l in Get-Content -LiteralPath $lista) {
                $n = $l.Trim()
                if ($n -match '^vodka\.exe\.[A-Za-z0-9\-]+$') { Remove-Item -LiteralPath (Join-Path $binDir $n) -Force -ErrorAction SilentlyContinue }
            }
            Remove-Item -LiteralPath $lista -Force
        } catch {}
    }
}

# El paquete trae el lanzador nuevo como bin\WISKY-lanzador.exe: WISKY.exe no se puede sobrescribir mientras esta abierto,
# pero si cambiar de nombre. Lo de antes queda como WISKY.exe.viejo y se borra la proxima vez.
function Poner-Lanzador {
    $traido = Join-Path $binDir 'WISKY-lanzador.exe'
    $aparte = "$exeLanzador.viejo"
    try { if (Test-Path -LiteralPath $aparte) { Remove-Item -LiteralPath $aparte -Force -ErrorAction Stop } } catch {}
    if (-not (Test-Path -LiteralPath $traido)) { return }
    if ((Test-Path -LiteralPath $exeLanzador) -and (Hash-De $exeLanzador) -ne (Hash-De $traido)) { Move-Item -LiteralPath $exeLanzador -Destination $aparte -Force -ErrorAction Stop }
    if (-not (Test-Path -LiteralPath $exeLanzador)) {
        try { Copy-Item -LiteralPath $traido -Destination $exeLanzador -Force -ErrorAction Stop }
        catch { if (Test-Path -LiteralPath $aparte) { Move-Item -LiteralPath $aparte -Destination $exeLanzador -Force }; throw }
    }
    Remove-Item -LiteralPath $traido -Force -ErrorAction SilentlyContinue
}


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
        if (Test-Path (Join-Path $binDir 'vodka.exe.pgo')) {
            $c.perfTexto.Text = "Tu $nombreApp ya está perfilado con tu partida. Repítelo si cambias de driver, de versión o de forma de jugar."
            Texto-Boton $c.bPerfilar 'Perfilar otra vez'
        } else {
            $c.perfTexto.Text = "Ahora usas la $versionVodka oficial. Con una partida de perfilado queda compilada para tu i7 y optimizada con tu forma de jugar."
            Texto-Boton $c.bPerfilar 'Empezar el perfilado'
        }
    } else {
        $origen = ''
        try { $origen = (Get-Content (Join-Path $binDir 'perfil-origen.txt') -TotalCount 1 -ErrorAction Stop).Trim() } catch {}
        if (-not (Test-Path (Join-Path $binDir 'vodka.exe.perfilar'))) {
            $c.perfTexto.Text = "Esta versión no trae el perfilador. Pídele a tu colega que publique una nueva de $nombreApp."
            $c.bPerfilar.IsEnabled = $false
        } elseif ($origen -eq 'amigo') {
            $c.perfTexto.Text = "Tu $nombreApp ya va optimizado con TU partida. Puedes repetirlo cuando quieras (por ejemplo, si cambias de driver)."
        } else {
            $c.perfTexto.Text = "Ahora $nombreApp lleva la $versionVodka oficial. Con una partida tuya de perfilado quedará hecho a tu medida."
        }
        Texto-Boton $c.bPerfilar 'Empezar el perfilado'
    }
    $c.perfNota.Text = $(if ($equipo -eq 'mio') { 'Unos 35 min en total: 10 compilando, 15-20 jugando y 10 compilando otra vez. Mientras compila, el PC va cargado.' }
        else { "15-20 minutos jugando (algo más lento). Luego le mandas un archivo a tu colega y él te devuelve tu $nombreApp optimizado." })
}

function Boton-Perfilar([switch]$SinPreguntar) {
    if (Juego-Abierto) { $null = Aviso 'Cierra el juego primero.' 'Aviso'; return }
    if (Test-Path $marcaPerfil) {
        if (-not (Aviso "¿Cancelar el perfilado? $nombreApp vuelve a la versión de antes y no se guarda nada." 'Aviso' -SiNo)) { return }
        $antes = Join-Path $binDir $(if ($equipo -eq 'mio') { 'vodka.exe.antes-pgo' } else { 'vodka.exe.normal' })
        if (Test-Path $antes) { Copy-Item $antes $exeJuego -Force }
        Remove-Item $marcaPerfil -Force
        Poner-Estado 'Listo' '#5FD6A2' "Perfilado cancelado: $nombreApp vuelve a ir normal."
        Estado-Perfil; $script:verHecha = $false; Marcar-Version
        return
    }
    if ($equipo -eq 'mio') {
        $pgo1 = Join-Path $aqui 'pgo\pgo-vodka-1.cmd'
        if (-not (Test-Path $pgo1)) { throw "No encuentro $pgo1" }
        if (-not (Aviso "$guiaPerfil`n`n¿Empiezo? Se abre una ventana que compila unos 10 minutos." 'Info' -SiNo)) { return }
        Start-Process -FilePath $pgo1 -WorkingDirectory (Split-Path $pgo1)
        Poner-Estado 'Compilando' '#FFD166' 'Preparando el perfilado en otra ventana. Cuando ponga LISTO, pulsa Jugar.'
        $script:c.perfTexto.Text = 'Compilando el VODKA perfilador en otra ventana (unos 10 minutos). Cuando ponga LISTO, ve a Jugar.'
        $script:vigila.Start()
        return
    }
    $perf = Join-Path $binDir 'vodka.exe.perfilar'
    if (-not $SinPreguntar -and -not (Aviso "$guiaPerfil`n`n¿Empezamos?" 'Info' -SiNo)) { return }
    Copy-Item $exeJuego (Join-Path $binDir 'vodka.exe.normal') -Force
    Copy-Item $perf $exeJuego -Force
    if (Test-Path $perfilDir) { Get-ChildItem $perfilDir -Filter *.profraw | Remove-Item -Force }
    Set-Content -LiteralPath $marcaPerfil -Value "perfilado $(Get-Date)"
    Estado-Perfil; $script:verHecha = $false; Marcar-Version
    Poner-Estado 'Perfilando' '#FFD166' 'Partida de perfilado: juega 15-20 min y cierra el juego desde su ventana.'
    $script:c.navJugar.IsChecked = $true
}

function Fin-Perfilado {
    if ($equipo -eq 'mio') {
        $pgo2 = Join-Path $aqui 'pgo\pgo-vodka-2.cmd'
        if (Aviso ('Partida de perfilado terminada. ¿Termino ahora el perfilado? Se abre una ventana y tarda unos 10 minutos; ' +
            'cuando ponga LISTO, VODKA ya irá optimizado para tu PC.') 'Info' -SiNo) {
            Start-Process -FilePath $pgo2 -WorkingDirectory (Join-Path $aqui 'pgo')
            Poner-Estado 'Optimizando' '#FFD166' 'Terminando el perfilado en otra ventana.'
        }
        return
    }
    $raws = @(Get-ChildItem $perfilDir -Filter *.profraw -ErrorAction SilentlyContinue | Where-Object { $_.Length -gt 0 })
    # Cada muestra de fps son 5 s de juego. Con menos de 8 minutos en la ciudad el perfil vale de poco; lo ya jugado se suma.
    $jugados = 0; try { if ($script:ultima) { $jugados = [int][Math]::Floor($script:ultima.Muestras * 5 / 60) } } catch {}
    if ($raws.Count -gt 0 -and $jugados -lt 8) {
        if (Aviso "Has jugado $jugados min en la ciudad (la carga no cuenta) y para un buen perfil hacen falta unos 15.`n`n¿Juegas otro rato? Lo de ahora se guarda y se suma. Si dices que no, uso solo lo que hay." 'Aviso' -SiNo) {
            Poner-Estado 'Perfilando' '#FFD166' 'Pulsa Jugar y juega otro rato para completar el perfil.'
            return
        }
    }
    if ($raws.Count -eq 0) {
        $null = Aviso ("No se guardó el perfil. Pasa si el juego se cierra con un error o desde el Administrador de tareas.`n`n" +
            'Pulsa Jugar otra vez, juega otro rato y ciérralo desde su ventana (la X o Alt+F4). Si prefieres dejarlo, en Herramientas pulsa "Cancelar el perfilado".') 'Aviso'
        return
    }
    $normal = Join-Path $binDir 'vodka.exe.normal'
    if (Test-Path $normal) { Copy-Item $normal $exeJuego -Force }
    Remove-Item $marcaPerfil -Force
    $zip = Join-Path ([Environment]::GetFolderPath('Desktop')) ('PERFIL-WISKY-{0}-{1:dd-MM-HHmm}.zip' -f $amigoCorto, (Get-Date))
    $marcaVer = Join-Path $perfilDir 'vodka-version.txt'
    Set-Content -LiteralPath $marcaVer -Value $versionVodka -Encoding ASCII
    Compress-Archive -Path (@($raws.FullName) + $marcaVer) -DestinationPath $zip -Force
    Set-Content -LiteralPath $avisoPerfil -Value "$versionVodka hecho" -Encoding ASCII
    Get-ChildItem $perfilDir -Filter *.profraw | Remove-Item -Force -ErrorAction SilentlyContinue
    $script:verHecha = $false
    Set-Content -LiteralPath $perfilPendiente -Value $zip -Encoding UTF8
    $i = Leer-Informes
    if (Webhook-Valido $i.url) {
        # Con los informes apagados se pregunta antes de mandar nada.
        if ($i.activo -ne '0' -or (Aviso "¡Perfilado hecho! ¿Se lo mando a tu colega por Discord?" 'Info' -SiNo)) { Enviar-PerfilPendiente; return }
        Remove-Item -LiteralPath $perfilPendiente -Force -ErrorAction SilentlyContinue
    }
    Start-Process explorer.exe -ArgumentList "/select,`"$zip`""
    Poner-Estado 'Listo' '#5FD6A2' 'Perfil guardado en el escritorio.'
    $null = Aviso ("¡Perfilado hecho! Te he dejado en el escritorio este archivo:`n`n$(Split-Path -Leaf $zip)`n`n" +
        "Mándaselo a tu colega (por Discord o WhatsApp, como archivo). Si te pasa su enlace de Discord y lo pegas en Herramientas → Pegar enlace, se manda solo.`n`n" +
        "Cuando lo tenga listo te llegará como actualización. Mientras tanto, $nombreApp ya vuelve a ir normal.")
}

# Tras actualizar a una version nueva de VODKA hace falta otra partida de perfilado: el perfil de antes ya no sirve.
# Lo pide al abrir el lanzador (como mucho una vez al dia) hasta que se haga la partida.
$avisoPerfil = Join-Path $aqui 'perfil-aviso.txt'
function Pedir-Perfil {
    if ($equipo -ne 'amigo' -or (Test-Path $marcaPerfil) -or (Juego-Abierto)) { return }
    if (-not (Test-Path (Join-Path $binDir 'vodka.exe.perfilar'))) { return }
    $origen = ''; $antes = ''
    try { $origen = (Get-Content (Join-Path $binDir 'perfil-origen.txt') -TotalCount 1 -ErrorAction Stop).Trim() } catch {}
    if ($origen -eq 'amigo') { return }
    try { $antes = (Get-Content $avisoPerfil -TotalCount 1 -ErrorAction Stop).Trim() } catch {}
    $hoy = '{0:yyyy-MM-dd}' -f (Get-Date)
    if ($antes -eq "$versionVodka hecho" -or $antes -eq "$versionVodka $hoy") { return }
    Set-Content -LiteralPath $avisoPerfil -Value "$versionVodka $hoy" -Encoding ASCII
    $txt = "Tienes WISKY con VODKA $versionVodka. Como es una versión nueva, hay que repetir la partida de perfilado para que tu colega te la optimice.`n`n" +
        "Son 15-20 minutos jugando como siempre (irá algo más lento). La primera vez tarda más de 15 minutos en entrar: no lo cierres mientras carga. Cierra el juego desde su ventana: el archivo PERFIL-WISKY sale en tu escritorio y, si tienes conectado el Discord de tu colega, se le manda solo.`n`n" +
        "¿La preparo ahora? Si dices que no, puedes jugar normal y te lo recuerdo otro día."
    if (Aviso $txt 'Info' -SiNo) { Boton-Perfilar -SinPreguntar }
}

# El perfil de tu amigo llega a tu canal de Discord: al descargarlo, el lanzador lo ve en Descargas y ofrece compilarlo.
$perfilesVistos = Join-Path $aqui 'amigo\perfiles-vistos.txt'
$script:preguntandoPerfil = $false
function Buscar-PerfilAmigo {
    if ($equipo -ne 'mio' -or $script:preguntandoPerfil -or (Juego-Abierto)) { return }
    $dl = $null
    try { $dl = (New-Object -ComObject Shell.Application).Namespace('shell:Downloads').Self.Path } catch {}
    if (-not $dl) { $dl = Join-Path $env:USERPROFILE 'Downloads' }
    $vistos = @(); try { $vistos = @(Get-Content -LiteralPath $perfilesVistos -Encoding UTF8 -ErrorAction Stop) } catch {}
    $f = Get-ChildItem -LiteralPath $dl -Filter 'PERFIL-WISKY*.zip' -ErrorAction SilentlyContinue |
        Where-Object { $_.Length -gt 0 -and $_.LastWriteTime -gt (Get-Date).AddDays(-7) -and $vistos -notcontains "$($_.Name)|$($_.Length)" } |
        Sort-Object LastWriteTime -Descending | Select-Object -First 1
    if (-not $f) { return }
    $script:preguntandoPerfil = $true
    try {
        Add-Content -LiteralPath $perfilesVistos -Value "$($f.Name)|$($f.Length)" -Encoding UTF8
        $quien = if ($f.Name -match '^PERFIL-WISKY-([^\W\d]+)-') { $Matches[1] } else { 'tu amigo' }
        if (Aviso "Ha llegado el perfil de $quien ($($f.Name)). ¿Compilo ahora su versión optimizada?`n`nTarda unos 10-25 minutos en otra ventana; mejor no jugar mientras. Al acabar, dile a Claude «publica Wisky» y le llega como actualización." 'Info' -SiNo) {
            $rec = Join-Path $aqui 'amigo\recibidos'
            New-Item -ItemType Directory -Force $rec | Out-Null
            Copy-Item -LiteralPath $f.FullName -Destination $rec -Force
            Compilar-Amigo (Join-Path $rec $f.Name) -SinPreguntar
        } else { $script:c.herrEstado.Text = "Cuando quieras: Herramientas → Usar su perfil, y elige $($f.Name)." }
    } finally { $script:preguntandoPerfil = $false }
}

function Compilar-Amigo([string]$perfil, [switch]$SinPreguntar) {
    $cmd = Join-Path $aqui 'amigo\compilar-amigo.cmd'
    if (-not (Test-Path $cmd)) { throw "No encuentro $cmd" }
    $txt = if ($perfil) { "Compilo el VODKA de tu amigo con SU perfil ($(Split-Path -Leaf $perfil)).`n`n" } else { "Rehago el VODKA de tu amigo con su perfil si ya te lo mandó; si no, con la $versionVodka oficial.`n`n" }
    $txt += 'Se abre una ventana: tarda unos 10-25 minutos, deja Instalar WISKY.exe en tu escritorio y el paquete listo; luego dile a Claude «publica Wisky» para que a tu amigo le salga la actualización. Mejor no jugar mientras. ¿Empiezo?'
    if (-not $SinPreguntar -and -not (Aviso $txt 'Info' -SiNo)) { return }
    if ($perfil) { Start-Process -FilePath $cmd -ArgumentList "`"$perfil`"" -WorkingDirectory (Split-Path $cmd) }
    else { Start-Process -FilePath $cmd -WorkingDirectory (Split-Path $cmd) }
    $script:c.herrEstado.Text = 'Compilando el WISKY de tu amigo en otra ventana. Al acabar, dile a Claude «publica Wisky».'
}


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
    $t2 = New-Object System.Windows.Controls.TextBlock -Property @{ Text = ('{0}, {1:N1} MB' -f $tipo, ($m.Tam / 1MB)); FontSize = 13
        Foreground = [Windows.Media.BrushConverter]::new().ConvertFromString('#B7A7C6') }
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
                Foreground = [Windows.Media.BrushConverter]::new().ConvertFromString('#B7A7C6') }))
        }
        $act = @($lista | Where-Object Activo).Count
        $c.modsCuenta.Text = "$act de $($lista.Count) activos"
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


# ---------------------------------------------------------------------------- actualizaciones solas (WISKY, amigo)
# Las versiones se publican en GitHub (rama 'descargas' de noraxrodriguez-cyber/Wisky): latest.json dice cual es la
# ultima, donde esta su WISKY-<version>.zip con la carpeta entera y su SHA-256. El lanzador mira al abrirse si hay una nueva y la pone con un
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
    $u = "https://raw.githubusercontent.com/$repo/descargas/latest.json?t=$([DateTime]::UtcNow.Ticks)"
    $r = Invoke-RestMethod -Uri $u -TimeoutSec 15 -Headers @{ 'User-Agent' = 'wisky-lanzador'; 'Cache-Control' = 'no-cache' }
    [pscustomobject]@{ Tag = [string]$r.tag; Fecha = [datetime]$r.fecha; Notas = [string]$r.notas
        Url = [string]$r.url; Tam = [long]$r.tam; Sha = ([string]$r.sha).ToUpperInvariant() }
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
    Poner-Estado 'Nueva versión' '#FFB13D' "Hay WISKY $($r.Tag): Herramientas → Actualizar."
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
    Poner-Estado 'Actualizando' '#FFB13D' 'Descargando la versión nueva...'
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
            $null = robocopy $dir $aqui /E /R:2 /W:2 /XF WISKY.exe lanzador.ini options.ini game-dir.txt informes.ini /XD data logs cache copias-partidas perfil /NFL /NDL /NJH /NJS /NP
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
            Poner-Estado 'Listo' '#5FD6A2' 'La actualización no se hizo; sigues con la de antes.'
            $null = Aviso "No se pudo actualizar: $($_.Exception.Message)`n`nSigues con la versión de antes." 'Error'
        }
    }
}


# ------------------------------------------------------------------ informes a tu colega (WISKY, por webhook de Discord)
# El enlace del webhook NO va en el paquete (el repositorio es publico): tu amigo lo pega una vez desde el portapapeles
# y queda en informes.ini, que las actualizaciones no tocan. Al terminar cada partida se manda un resumen con el
# play.log comprimido.
$informesIni = Join-Path $aqui 'informes.ini'

function Leer-Informes {
    $r = @{ url = ''; activo = '1' }
    if (Test-Path -LiteralPath $informesIni) {
        foreach ($l in Get-Content -LiteralPath $informesIni) { if ($l -match '^\s*(\w+)\s*=\s*(.*?)\s*$') { $r[$Matches[1]] = $Matches[2] } }
    }
    return $r
}
function Guardar-Informes([hashtable]$h) {
    Set-Content -LiteralPath $informesIni -Value @("url=$($h.url)", "activo=$($h.activo)") -Encoding ASCII
}
function Webhook-Valido([string]$u) {
    return $u -match '^https://(?:ptb\.|canary\.)?(?:discord|discordapp)\.com/api/webhooks/\d+/[A-Za-z0-9_\-]+$'
}

function Estado-Informes {
    $i = Leer-Informes
    $c = $script:c
    $script:cargandoInf = $true
    try {
        if (Webhook-Valido $i.url) {
            $c.chkInformes.IsEnabled = $true
            $c.chkInformes.IsChecked = ($i.activo -ne '0')
            $c.infTexto.Text = $(if ($i.activo -ne '0') { 'Conectado: al terminar cada partida se manda el informe a tu colega.' } else { 'Conectado, pero apagado: no se manda nada.' })
            $c.bInfEnviar.IsEnabled = $true
        } else {
            $c.chkInformes.IsChecked = $false
            $c.chkInformes.IsEnabled = $false
            $c.infTexto.Text = 'Sin conectar. Copia el enlace que te pasó tu colega por Discord y pulsa "Pegar enlace".'
            $c.bInfEnviar.IsEnabled = $false
        }
    } finally { $script:cargandoInf = $false }
}

$enviarInforme = {
    param($url, $texto, $archivos, $pc, $quien)
    Add-Type -AssemblyName System.Net.Http
    Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    # Datos del PC (para saber con que driver y que piezas pasa cada cosa).
    try {
        $cpu = (Get-CimInstance Win32_Processor | Select-Object -First 1).Name.Trim()
        $gpu = Get-CimInstance Win32_VideoController | Where-Object { $_.Name -match 'NVIDIA|AMD|Radeon|Intel' } | Select-Object -First 1
        $ram = [math]::Round((Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory / 1GB)
        $velRam = (Get-CimInstance Win32_PhysicalMemory | Select-Object -First 1).ConfiguredClockSpeed
        $pc = "$cpu · $($gpu.Name) (driver $($gpu.DriverVersion)) · $ram GB RAM a $velRam MHz"
    } catch {}
    $zip = Join-Path $env:TEMP ('wisky-informe-{0:yyyyMMdd-HHmmss}.zip' -f (Get-Date))
    $z = [IO.Compression.ZipFile]::Open($zip, 'Create')
    try {
        foreach ($f in $archivos) {
            if (-not (Test-Path -LiteralPath $f)) { continue }
            $e = $z.CreateEntry((Split-Path -Leaf $f), [IO.Compression.CompressionLevel]::Optimal)
            $o = $e.Open()
            try {
                $i = [IO.File]::Open($f, 'Open', 'Read', 'ReadWrite')
                try { if ($i.Length -gt 40MB) { [void]$i.Seek(-40MB, 'End') }; $i.CopyTo($o) } finally { $i.Dispose() }
            } finally { $o.Dispose() }
        }
        $e = $z.CreateEntry('resumen.txt'); $w = New-Object IO.StreamWriter($e.Open(), [Text.Encoding]::UTF8)
        try { $w.Write("$texto`r`n`r`nPC: $pc") } finally { $w.Dispose() }
    } finally { $z.Dispose() }
    $contenido = "$texto`nPC: $pc"
    if ($contenido.Length -gt 1900) { $contenido = $contenido.Substring(0, 1900) + '…' }
    $cliente = New-Object System.Net.Http.HttpClient
    $cliente.Timeout = [TimeSpan]::FromSeconds(90)
    $m = New-Object System.Net.Http.MultipartFormDataContent
    $json = @{ username = $quien; content = $contenido } | ConvertTo-Json -Compress
    $m.Add((New-Object System.Net.Http.StringContent($json, [Text.Encoding]::UTF8, 'application/json')), 'payload_json')
    $tam = (Get-Item $zip).Length
    if ($tam -lt 9MB) {
        $bytes = [IO.File]::ReadAllBytes($zip)
        $fc = New-Object System.Net.Http.ByteArrayContent(, $bytes)
        $fc.Headers.ContentType = New-Object System.Net.Http.Headers.MediaTypeHeaderValue('application/zip')
        $m.Add($fc, 'files[0]', (Split-Path -Leaf $zip))
    }
    $r = $cliente.PostAsync($url, $m).Result
    Remove-Item $zip -ErrorAction SilentlyContinue
    $cliente.Dispose()
    return [int]$r.StatusCode
}

# informe-ultimo.txt: la hora del log de la ultima partida mandada. Si no coincide al abrir, falta por mandar.
$informeUltimo = Join-Path $aqui 'informe-ultimo.txt'
function Hora-Log {
    $h = [long]0
    foreach ($f in $logPath, "$logPath.err") { if (Test-Path -LiteralPath $f) { $h = [Math]::Max($h, (Get-Item -LiteralPath $f).LastWriteTimeUtc.Ticks) } }
    return "$h"
}

function Enviar-Informe([string]$cabecera, [string]$resumen) {
    $i = Leer-Informes
    if (-not (Webhook-Valido $i.url)) { return }
    $ver = try { Version-Local } catch { '' }
    $perfilando = Test-Path $marcaPerfil
    $exe = try { $v = Version-Actual; if ($v) { $v.Titulo } else { 'otra' } } catch { '?' }
    $texto = "**$amigoCorto** · WISKY $ver · $('{0:dd/MM HH:mm}' -f (Get-Date))`n$cabecera`nVersión: $exe$(if ($perfilando) { ' · PERFILANDO' })`n```````n$resumen`n``````"
    $archivos = @($logPath, "$logPath.err", (Join-Path $aqui 'data\7952987A\crashes.log'), $cfgPath, $optionsPath)
    $script:horaInforme = Hora-Log
    $script:c.infTexto.Text = 'Enviando el informe...'
    En-Fondo $enviarInforme @($i.url, $texto, $archivos, '', "$amigoCorto (WISKY)") {
        param($codigo, $err)
        if ($codigo -ge 200 -and $codigo -lt 300) {
            Set-Content -LiteralPath $informeUltimo -Value $script:horaInforme -Encoding ASCII
            $script:c.infTexto.Text = "Informe enviado a tu colega ($('{0:HH:mm}' -f (Get-Date)))."
        } else { $script:c.infTexto.Text = "No se pudo mandar el informe ($(if ($err) { $err } else { "código $codigo" })). Lo intento al volver a abrir el lanzador." }
    }
}

# Cabecera del informe segun como acabo la partida, con las ultimas lineas del log si fallo.
function Cabecera-Fin([int]$codigo, [string]$significado) {
    if (-not $significado) { return '✅ Partida terminada bien' }
    if ($codigo -eq -1073741510) { return "⚠️ $significado" }
    $fin = (Final-Log).Trim()
    if ($fin.Length -gt 750) { $fin = $fin.Substring($fin.Length - 750) }
    return "🚨 **CRASH** (código $codigo · 0x$($codigo.ToString('X8')))`n$significado" + $(if ($fin) { "`n```````n$($fin -replace '```', "'''")`n``````" })
}

# Al abrir: una partida cuyo informe no salio (se cerro el lanzador, no habia Internet, o se colgo o apago el PC).
function Revisar-InformePendiente {
    $i = Leer-Informes
    if ($i.activo -eq '0' -or -not (Webhook-Valido $i.url) -or (Juego-Abierto)) { return }
    $h = Hora-Log
    if ($h -eq '0') { return }
    $antes = ''; try { $antes = (Get-Content -LiteralPath $informeUltimo -TotalCount 1 -ErrorAction Stop).Trim() } catch {}
    if (-not $antes) { Set-Content -LiteralPath $informeUltimo -Value $h -Encoding ASCII; return }   # primera vez: solo lo apunta
    if ($antes -eq $h -or [long]$h -lt (Get-Date).ToUniversalTime().AddDays(-7).Ticks) { return }
    # launch.ps1 junta play.log.err con play.log al acabar: si sigue suelto, la partida no llego a terminar.
    $cab = if (Test-Path -LiteralPath "$logPath.err") {
        $fin = @(Get-Content -LiteralPath "$logPath.err" -Tail 6 -ErrorAction SilentlyContinue | ForEach-Object { $l = $_ -replace '\x1b\[[0-9;]*m', ''; $l.Substring(0, [Math]::Min(150, $l.Length)) }) -join "`n"
        "🚨 **CRASH**: la última partida no llegó a terminar (se apagó o se colgó el PC, o se cerró todo de golpe).`n```````n$($fin -replace '```', "'''")`n``````"
    } else { '🕓 Informe atrasado de la última partida' }
    Enviar-Informe $cab (Resumen-Partida)
}

# ------------------------------------------------------------------ el perfil, a tu colega por el mismo Discord
# perfil-pendiente.txt: ruta del PERFIL-WISKY que falta por mandar. perfil-enviado.txt: el ultimo mandado.
$perfilPendiente = Join-Path $aqui 'perfil-pendiente.txt'
$perfilEnviado = Join-Path $aqui 'perfil-enviado.txt'
$script:enviandoPerfil = $false
$mandarPerfil = {
    param($url, $zip, $texto, $quien, $buzon)
    Add-Type -AssemblyName System.Net.Http
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    $cliente = New-Object System.Net.Http.HttpClient
    $cliente.Timeout = [TimeSpan]::FromSeconds(120)
    $m = New-Object System.Net.Http.MultipartFormDataContent
    $bytes = [IO.File]::ReadAllBytes($zip)
    $nombre = Split-Path -Leaf $zip
    # 1) Al buzon: sustituye el archivo del mensaje fijo. Si el enlace es de otro webhook contesta 404 y se manda como siempre.
    if ($buzon) {
        try {
            $mb = New-Object System.Net.Http.MultipartFormDataContent
            $jb = '{"attachments":[{"id":0,"filename":"' + $nombre + '"}]}'
            $mb.Add((New-Object System.Net.Http.StringContent($jb, [Text.Encoding]::UTF8, 'application/json')), 'payload_json')
            $fb = New-Object System.Net.Http.ByteArrayContent(, $bytes)
            $fb.Headers.ContentType = New-Object System.Net.Http.Headers.MediaTypeHeaderValue('application/zip')
            $mb.Add($fb, 'files[0]', $nombre)
            $pet = New-Object System.Net.Http.HttpRequestMessage((New-Object System.Net.Http.HttpMethod 'PATCH'), "$url/messages/$buzon")
            $pet.Content = $mb
            $rb = $cliente.SendAsync($pet).Result
            if ([int]$rb.StatusCode -ge 200 -and [int]$rb.StatusCode -lt 300) {
                # El perfil ya esta en el buzon: aviso con el enlace al boton de GitHub (cambiar el buzon no hace sonar Discord).
                # Si el aviso no sale no pasa nada: el horario de GitHub lo acaba recogiendo.
                $aviso = "📦 **Perfil listo** de $quien`: $nombre`nPara compilarlo ya: <https://github.com/noraxrodriguez-cyber/Wisky/actions/workflows/wisky.yml> → **Run workflow** → deja «perfil» → **Run workflow**.`nSi no lo pulsas, GitHub lo recogerá solo, aunque puede tardar horas. Si ya ha salido «⚙️ Ha llegado el perfil», no hace falta."
                $ja = @{ username = $quien; content = $aviso } | ConvertTo-Json -Compress
                foreach ($vez in 1, 2) {
                    try {
                        $ra = $cliente.PostAsync($url, (New-Object System.Net.Http.StringContent($ja, [Text.Encoding]::UTF8, 'application/json'))).Result
                        if ([int]$ra.StatusCode -ge 200 -and [int]$ra.StatusCode -lt 300) { break }
                    } catch {}
                    Start-Sleep -Seconds 3
                }
                $cliente.Dispose()
                return [int]$rb.StatusCode
            }
        } catch {}
    }
    # 2) Como mensaje normal, para compilarlo a mano.
    $json = @{ username = $quien; content = $texto } | ConvertTo-Json -Compress
    $m.Add((New-Object System.Net.Http.StringContent($json, [Text.Encoding]::UTF8, 'application/json')), 'payload_json')
    $fc = New-Object System.Net.Http.ByteArrayContent(, $bytes)
    $fc.Headers.ContentType = New-Object System.Net.Http.Headers.MediaTypeHeaderValue('application/zip')
    $m.Add($fc, 'files[0]', (Split-Path -Leaf $zip))
    $r = $cliente.PostAsync($url, $m).Result
    $cliente.Dispose()
    return [int]$r.StatusCode
}

function Perfil-Pendiente {
    try {
        $z = (Get-Content -LiteralPath $perfilPendiente -TotalCount 1 -Encoding UTF8 -ErrorAction Stop).Trim()
        if ($z -and (Test-Path -LiteralPath $z)) { return $z }
    } catch {}
    return $null
}

function Enviar-PerfilPendiente {
    $zip = Perfil-Pendiente
    $i = Leer-Informes
    if (-not $zip -or $script:enviandoPerfil -or -not (Webhook-Valido $i.url)) { return }
    $script:perfilZip = Split-Path -Leaf $zip
    if ((Get-Item -LiteralPath $zip).Length -ge 9MB) {
        Remove-Item -LiteralPath $perfilPendiente -Force
        $null = Aviso "El archivo $($script:perfilZip) es demasiado grande para mandarlo solo. Pásaselo tú a tu colega: está en tu escritorio." 'Aviso'
        return
    }
    $script:enviandoPerfil = $true
    Poner-Estado 'Enviando' '#FFD166' 'Mandando tu perfil a tu colega...'
    $texto = "🎯 **$amigoCorto** ha terminado la partida de perfilado (VODKA $versionVodka).`nDescarga este archivo con tu WISKY abierto y te preguntará si lo compila."
    En-Fondo $mandarPerfil @($i.url, $zip, $texto, "$amigoCorto (WISKY)", $buzon) {
        param($codigo, $err)
        $script:enviandoPerfil = $false
        if ($codigo -ge 200 -and $codigo -lt 300) {
            Remove-Item -LiteralPath $perfilPendiente -Force -ErrorAction SilentlyContinue
            Set-Content -LiteralPath $perfilEnviado -Value $script:perfilZip -Encoding UTF8
            Poner-Estado 'Listo' '#5FD6A2' 'Perfil enviado a tu colega.'
            $null = Aviso "¡Perfil enviado! No tienes que hacer nada más.`n`nEn unas horas tendrás tu versión optimizada: el lanzador te avisará al abrirse."
        } else {
            Poner-Estado 'Listo' '#5FD6A2' 'No se pudo mandar el perfil.'
            $null = Aviso ("No se pudo mandar el perfil ($(if ($err) { $err } else { "código $codigo" })). Lo intento otra vez la próxima vez que abras el lanzador.`n`n" +
                "Si tienes prisa, mándale tú el archivo $($script:perfilZip), que está en tu escritorio.") 'Aviso'
        }
    }
}

# Al abrir: lo que quedara por mandar, o un perfil de esta version hecho antes de que esto existiera.
function Revisar-PerfilPendiente {
    if (-not (Perfil-Pendiente) -and -not (Test-Path -LiteralPath $perfilEnviado) -and (Webhook-Valido (Leer-Informes).url)) {
        $antes = ''; $origen = ''
        try { $antes = (Get-Content $avisoPerfil -TotalCount 1 -ErrorAction Stop).Trim() } catch {}
        try { $origen = (Get-Content (Join-Path $binDir 'perfil-origen.txt') -TotalCount 1 -ErrorAction Stop).Trim() } catch {}
        if ($antes -eq "$versionVodka hecho" -and $origen -ne 'amigo') {
            $z = Get-ChildItem -LiteralPath ([Environment]::GetFolderPath('Desktop')) -Filter 'PERFIL-WISKY-*.zip' -ErrorAction SilentlyContinue |
                Sort-Object LastWriteTime -Descending | Select-Object -First 1
            if ($z) {
                if (Aviso "Tienes en el escritorio $($z.Name). ¿Se lo mando ahora a tu colega por Discord?`n`nSi ya se lo pasaste tú, di que no." 'Info' -SiNo) { Set-Content -LiteralPath $perfilPendiente -Value $z.FullName -Encoding UTF8 }
                else { Set-Content -LiteralPath $perfilEnviado -Value "$($z.Name) (a mano)" -Encoding UTF8 }
            }
        }
    }
    Enviar-PerfilPendiente
}



# ------------------------------------------------------------------------------------ actividad en Discord (Rich Presence)
# Lo mismo que hacia actividad_discord.py, pero desde el lanzador: se pone al pulsar Jugar y se quita al cerrar el juego.
# Habla con la app de Discord de este PC por su canal local. Los textos y la imagen se cambian en discord.ini.
$discordIni = Join-Path $aqui 'discord.ini'
function Leer-Discord {
    $d = @{ aplicacion = '1585395677670809856'; imagen = 'portada'; texto_imagen = 'Grand Theft Auto VI'; linea_1 = 'Modo historia'; linea_2 = 'Explorando Vice City' }
    if (Test-Path -LiteralPath $discordIni) {
        foreach ($l in Get-Content -LiteralPath $discordIni -Encoding UTF8) { if ($l -match '^\s*(\w+)\s*=\s*(.*?)\s*$') { $d[$Matches[1]] = $Matches[2] } }
    }
    return $d
}

$hiloDiscord = {
    param($s)
    $utf = New-Object Text.UTF8Encoding $false
    function Mandar($p, [int]$op, [string]$json) {
        $b = $utf.GetBytes($json); $todo = New-Object byte[] (8 + $b.Length)
        [BitConverter]::GetBytes($op).CopyTo($todo, 0); [BitConverter]::GetBytes([int]$b.Length).CopyTo($todo, 4); $b.CopyTo($todo, 8)
        if (-not $p.WriteAsync($todo, 0, $todo.Length).Wait(5000)) { throw 'Discord no responde.' }
    }
    function Trozo($p, [int]$n) {
        $b = New-Object byte[] $n; $van = 0
        while ($van -lt $n) {
            $t = $p.ReadAsync($b, $van, $n - $van)
            if (-not $t.Wait(5000)) { throw 'Discord no responde.' }
            if ($t.Result -le 0) { throw 'Discord ha cerrado la conexion.' }
            $van += $t.Result
        }
        return , $b
    }
    # Espera la respuesta a lo que se acaba de mandar.
    function Recibir($p) {
        while ($true) {
            $c = Trozo $p 8; $op = [BitConverter]::ToInt32($c, 0); $n = [BitConverter]::ToInt32($c, 4)
            if ($n -lt 0 -or $n -gt 1MB) { throw 'Respuesta de Discord sin sentido.' }
            $txt = $(if ($n) { $utf.GetString((Trozo $p $n)) } else { '{}' })
            if ($op -eq 3) { Mandar $p 4 $txt; continue }
            $r = $txt | ConvertFrom-Json
            if ($op -eq 2) { throw "Discord dice: $($r.message)" }
            if ($r.evt -eq 'ERROR') { throw "Discord dice: $($r.data.message)" }
            return
        }
    }
    function Poner($p, $act) {
        $o = @{ cmd = 'SET_ACTIVITY'; nonce = [guid]::NewGuid().ToString(); args = @{ pid = $PID; activity = $act } }
        Mandar $p 1 ($o | ConvertTo-Json -Depth 6 -Compress); Recibir $p
    }
    $cfg = $s.Cfg; $act = @{ timestamps = @{ start = $s.Inicio } }
    if ($cfg.linea_1) { $act.details = $cfg.linea_1 }
    if ($cfg.linea_2) { $act.state = $cfg.linea_2 }
    if ($cfg.imagen) { $act.assets = @{ large_image = $cfg.imagen }; if ($cfg.texto_imagen) { $act.assets.large_text = $cfg.texto_imagen } }
    $tubo = $null
    while (-not $s.Salir) {
        try {
            if (-not $tubo) {
                # El canal no se llama igual en todas las versiones de Discord: primero los que haya abiertos.
                $canales = @(); try { $canales = @([IO.Directory]::GetFiles('\\.\pipe\') | ForEach-Object { $_ -replace '^.*\\', '' } | Where-Object { $_ -like 'discord-ipc-*' }) } catch {}
                $canales = @($canales + (0..9 | ForEach-Object { "discord-ipc-$_" }) | Select-Object -Unique)
                $fallo = 'Discord no esta abierto.'
                foreach ($n in $canales) {
                    $t = $null
                    try {
                        $t = New-Object IO.Pipes.NamedPipeClientStream('.', $n, [IO.Pipes.PipeDirection]::InOut, [IO.Pipes.PipeOptions]::Asynchronous)
                        $t.Connect(200)
                    } catch { if ($t) { $t.Dispose() }; continue }
                    try {
                        Mandar $t 0 (@{ v = 1; client_id = $cfg.aplicacion } | ConvertTo-Json -Compress); Recibir $t
                        $tubo = $t; break
                    } catch { $fallo = $_.Exception.Message; $t.Dispose() }
                }
                if (-not $tubo) { throw $fallo }
            }
            Poner $tubo $act
            $s.Puesta = $true; $s.Estado = 'Puesta en Discord.'
        } catch {
            $s.Estado = $_.Exception.Message
            if ($tubo) { $tubo.Dispose(); $tubo = $null }
        }
        # Se repite cada 15 s, por si Discord se abre despues o se reinicia.
        for ($i = 0; $i -lt 60 -and -not $s.Salir; $i++) { Start-Sleep -Milliseconds 250 }
    }
    if ($tubo) { try { Poner $tubo $null } catch {}; $tubo.Dispose() }
}

function Discord-Quitar {
    if ($script:discord) { $script:discord.Salir = $true; $script:discord = $null }
}
function Discord-Poner {
    Discord-Quitar
    if (-not $script:c.chkDiscord.IsChecked) { return }
    $inicio = [long][Math]::Floor(((Get-Date).ToUniversalTime() - [datetime]'1970-01-01').TotalSeconds)
    $script:discord = [hashtable]::Synchronized(@{ Salir = $false; Puesta = $false; Estado = 'Conectando con Discord...'; Inicio = $inicio; Cfg = (Leer-Discord) })
    $script:psDiscord = [PowerShell]::Create()
    [void]$script:psDiscord.AddScript($hiloDiscord).AddArgument($script:discord)
    [void]$script:psDiscord.BeginInvoke()
}

# ------------------------------------------------------------------------------------------------ ventana principal
$ico = 'FontFamily="Segoe Fluent Icons, Segoe MDL2 Assets"'
$letraT = "FontFamily=`"$fuenteT`""
function Nav([string]$nombre, [string]$texto, [string]$tecla) { return "<RadioButton x:Name=`"$nombre`" Style=`"{StaticResource Nav}`" GroupName=`"nav`" Content=`"$texto`" ToolTip=`"Ctrl+$tecla`"/>" }
function Tarjeta-Inicio([string]$margen = '0,0,0,18') { return "<Border CornerRadius=`"12`" Background=`"{StaticResource FondoTarjeta}`" Padding=`"20,14`" Margin=`"$margen`">" }
function Seccion([string]$t) { return "<TextBlock Text=`"$(Texto-Xml $t)`" $letraT FontSize=`"21`" FontWeight=`"SemiBold`" Margin=`"2,4,0,8`"/>" }
function Fila([string]$titulo, [string]$desc, [string]$derecha) {
    $d = if ($desc) { "<TextBlock Text=`"$(Texto-Xml $desc)`" FontSize=`"13`" Foreground=`"{StaticResource Gris}`" TextWrapping=`"Wrap`"/>" } else { '' }
    return @"
<Grid Margin="0,7">
  <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
  <StackPanel VerticalAlignment="Center" Margin="0,0,20,0"><TextBlock Text="$(Texto-Xml $titulo)" FontWeight="Medium"/>$d</StackPanel>
  <WrapPanel Grid.Column="1" VerticalAlignment="Center" HorizontalAlignment="Right">$derecha</WrapPanel>
</Grid>
"@
}
function Interruptor([string]$nombre, [string]$titulo, [string]$desc) {
    return "<CheckBox x:Name=`"$nombre`" Style=`"{StaticResource Interruptor}`"><StackPanel><TextBlock Text=`"$(Texto-Xml $titulo)`" FontWeight=`"Medium`"/><TextBlock Text=`"$(Texto-Xml $desc)`" FontSize=`"13`" Foreground=`"{StaticResource Gris}`" TextWrapping=`"Wrap`"/></StackPanel></CheckBox>"
}
function Boton([string]$nombre, [string]$glifo, [string]$texto, [string]$tip = '') {
    $t = if ($tip) { "ToolTip=`"$(Texto-Xml $tip)`"" } else { '' }
    return "<Button x:Name=`"$nombre`" Style=`"{StaticResource Secundario}`" $t><StackPanel Orientation=`"Horizontal`"><TextBlock Text=`"$glifo`" $ico FontSize=`"14`" Foreground=`"{StaticResource Acento}`" VerticalAlignment=`"Center`" Margin=`"0,0,9,0`"/><TextBlock Text=`"$(Texto-Xml $texto)`" VerticalAlignment=`"Center`"/></StackPanel></Button>"
}
function Dato([string]$nombre, [string]$titulo, [int]$tam = 28, [string]$extra = '') {
    $der = $(if ($extra -match 'cifra') { 30 } else { 8 })
    return "<StackPanel $extra Margin=`"0,0,$der,0`"><TextBlock x:Name=`"$nombre`" Text=`"–`" $letraT FontSize=`"$tam`" FontWeight=`"SemiBold`"/><TextBlock Text=`"$(Texto-Xml $titulo)`" FontSize=`"13`" Foreground=`"{StaticResource Gris}`" TextWrapping=`"Wrap`"/></StackPanel>"
}

# --- Pagina Jugar
$tarjetas = ''
for ($i = 0; $i -lt $modos.Count; $i++) {
    $m = $modos[$i]
    $tarjetas += @"
<RadioButton x:Name="modo$i" Style="{StaticResource Tarjeta}" GroupName="modo" Tag="$i" ToolTip="$(Texto-Xml $m.Consejo)">
  <StackPanel>
    <TextBlock Text="$(Texto-Xml $m.Titulo)" FontWeight="SemiBold" FontSize="16"/>
    <TextBlock x:Name="det$i" FontSize="13" Opacity="0.85"/>
  </StackPanel>
</RadioButton>
"@
}
$pagJugar = @"
<ScrollViewer x:Name="pagJugar" VerticalScrollBarVisibility="Auto">
<StackPanel>
  <Border CornerRadius="12" Background="{StaticResource FondoTarjeta}"><UniformGrid Columns="4">$tarjetas</UniformGrid></Border>
  <TextBlock x:Name="consejo" FontSize="13" Foreground="{StaticResource Gris}" TextWrapping="Wrap" Margin="4,8,0,12"/>
  <Grid Height="262">
    <Grid.ColumnDefinitions><ColumnDefinition Width="300"/><ColumnDefinition Width="16"/><ColumnDefinition Width="*"/><ColumnDefinition Width="16"/><ColumnDefinition Width="300"/></Grid.ColumnDefinitions>
    <Border CornerRadius="12" Background="{StaticResource FondoTarjeta}" Padding="20,14">
      <DockPanel>
        <Grid DockPanel.Dock="Top" Margin="0,0,0,8">
          <StackPanel VerticalAlignment="Center"><TextBlock Text="Fps reales" FontWeight="SemiBold"/><TextBlock x:Name="pantalla" FontSize="13" Foreground="{StaticResource Gris}"/></StackPanel>
          <StackPanel Orientation="Horizontal" HorizontalAlignment="Right">
            <Button x:Name="menos" Style="{StaticResource Paso}" Content="&#xE738;" ToolTip="Un fps menos"/>
            <TextBlock x:Name="numFps" Text="30" $letraT FontSize="34" FontWeight="SemiBold" Width="50" TextAlignment="Center" VerticalAlignment="Center"/>
            <Button x:Name="mas" Style="{StaticResource Paso}" Content="&#xE710;" ToolTip="Un fps más"/>
          </StackPanel>
        </Grid>
        <UniformGrid Columns="1" Rows="3">
          $(Interruptor 'chkFg' 'Frame Generation' 'El doble de imágenes en pantalla')
          $(Interruptor 'chkCerrar' 'Cerrar lo que sobra' 'Nunca Discord ni SteelSeries')
          $(Interruptor 'chkContador' 'Contador de fps' 'F9 lo quita o lo pone')
        </UniformGrid>
      </DockPanel>
    </Border>
    <Border Grid.Column="2" CornerRadius="12" Background="{StaticResource FondoTarjeta}" Padding="20,14">
      <DockPanel>
        <Grid DockPanel.Dock="Top">
          <TextBlock Text="Última partida" FontWeight="SemiBold"/>
          <TextBlock x:Name="ultFecha" HorizontalAlignment="Right" FontSize="13" Foreground="{StaticResource Gris}"/>
        </Grid>
        <Grid DockPanel.Dock="Bottom">
          <Grid.ColumnDefinitions><ColumnDefinition Width="1.05*"/><ColumnDefinition Width="*"/><ColumnDefinition Width="1.25*"/><ColumnDefinition Width="0.65*"/></Grid.ColumnDefinitions>
          $(Dato 'ultFps' 'fps de media')
          $(Dato 'ultClav' 'en su límite' 28 'Grid.Column="1" Background="Transparent" ToolTip="Parte de la partida en la que fue a los fps elegidos"')
          $(Dato 'ultReg' 'regularidad' 28 'Grid.Column="2" Background="Transparent" ToolTip="El 95 % de las imágenes sale en menos de este tiempo. Cuanto menos, más suave"')
          $(Dato 'ultTir' 'tirones' 28 'Grid.Column="3"')
        </Grid>
        <Border x:Name="ultGrafica" Margin="0,10,0,10"/>
      </DockPanel>
    </Border>
    <Border Grid.Column="4" CornerRadius="12" Background="{StaticResource FondoTarjeta}" Padding="20,14">
      <DockPanel>
        <Grid DockPanel.Dock="Top">
          <TextBlock Text="Esta semana" FontWeight="SemiBold"/>
          <TextBlock x:Name="semTotal" HorizontalAlignment="Right" FontSize="13" Foreground="{StaticResource Gris}"/>
        </Grid>
        <StackPanel DockPanel.Dock="Bottom">
          <Grid Margin="0,0,0,5"><TextBlock x:Name="metaNombre" FontSize="13" FontWeight="Medium"/><TextBlock x:Name="metaLleva" FontSize="13" HorizontalAlignment="Right" Foreground="{StaticResource Gris}"/></Grid>
          <Border x:Name="metaBarra" Height="6"/>
        </StackPanel>
        <Border x:Name="semGrafica" Margin="0,10,0,10"/>
      </DockPanel>
    </Border>
  </Grid>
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
        $gruposXaml += (Seccion $a.Grupo) + (Tarjeta-Inicio) + '<StackPanel>'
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
<StackPanel Margin="0,0,14,0">
  <TextBlock Text="Se guardan al momento y valen desde la próxima partida. Con el juego abierto, usa su menú (F10)." Foreground="{StaticResource Gris}" TextWrapping="Wrap" Margin="2,0,0,14"/>
  $gruposXaml
  $(Seccion 'Memoria')
  $(Tarjeta-Inicio)
    $(Fila 'Memoria para texturas' $textoMemoria $chipsPres)
  </Border>
</StackPanel>
</ScrollViewer>
"@

# --- Pagina Estadisticas
$pagStats = @"
<ScrollViewer x:Name="pagStats" VerticalScrollBarVisibility="Auto" Visibility="Collapsed">
<StackPanel Margin="0,0,14,0">
  <Grid Margin="0,0,0,16">
    <StackPanel Orientation="Horizontal" Margin="2,0,0,0">
      $(Dato 'totHoras' 'jugadas en total' 32 'Tag="cifra"')
      $(Dato 'totPartidas' 'partidas' 32 'Tag="cifra"')
      $(Dato 'totRacha' 'racha de ahora' 32 'Tag="cifra"')
      $(Dato 'totMejor' 'mejor racha' 32 'Tag="cifra"')
      $(Dato 'totLarga' 'la más larga' 32 'Tag="cifra"')
    </StackPanel>
    <StackPanel Orientation="Horizontal" HorizontalAlignment="Right" VerticalAlignment="Center">
      $(Boton 'bCompartir' '&#xE8C8;' 'Copiar imagen' 'Copia una tarjeta con tus horas para pegarla en Discord (Ctrl+V)')
      $(Boton 'bStatsAct' '&#xE72C;' 'Actualizar' 'Vuelve a leer los registros de tus partidas (F5)')
    </StackPanel>
  </Grid>
  $(Tarjeta-Inicio)
    <StackPanel>
      <Grid><TextBlock Text="Últimos 30 días" FontWeight="SemiBold"/><TextBlock x:Name="mesTotal" HorizontalAlignment="Right" FontSize="13" Foreground="{StaticResource Gris}"/></Grid>
      <Border x:Name="mesGrafica" Height="120" Margin="0,12,0,0"/>
    </StackPanel>
  </Border>
  <Grid><TextBlock Text="Objetivos" $letraT FontSize="21" FontWeight="SemiBold" Margin="2,4,0,8"/><TextBlock x:Name="objCuenta" HorizontalAlignment="Right" VerticalAlignment="Center" FontSize="13" Foreground="{StaticResource Gris}"/></Grid>
  <UniformGrid x:Name="listaObj" Columns="3" Margin="-5,0,-5,14"/>
  $(Seccion 'Partidas')
  <StackPanel x:Name="listaStats"/>
  <TextBlock x:Name="statsEstado" FontSize="13" Foreground="{StaticResource Gris}" Margin="2,8,0,8" TextWrapping="Wrap"/>
</StackPanel>
</ScrollViewer>
"@

# --- Pagina Partidas
$pagPartidas = @"
<DockPanel x:Name="pagPartidas" Visibility="Collapsed">
  <TextBlock DockPanel.Dock="Top" Text="Antes de cada partida se hace una copia automática y se guardan las 20 últimas. El juego cifra el dinero y las misiones, así que aquí se pueden copiar y recuperar, pero no cambiar."
             TextWrapping="Wrap" Foreground="{StaticResource Gris}" Margin="2,0,0,14"/>
  <Grid DockPanel.Dock="Bottom" Margin="0,12,0,0">
    <TextBlock x:Name="copias" Foreground="{StaticResource Gris}" FontSize="13" VerticalAlignment="Center" Margin="2,0,0,0"/>
    <StackPanel Orientation="Horizontal" HorizontalAlignment="Right">
      $(Boton 'bCarpCopias' '&#xE8B7;' 'Abrir la carpeta')
      $(Boton 'bRest' '&#xE777;' 'Recuperar una copia')
      $(Boton 'bCopia' '&#xE74E;' 'Hacer copia ahora')
    </StackPanel>
  </Grid>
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
  $(Seccion 'El WISKY de Fernando')
  $(Tarjeta-Inicio)
    <StackPanel>
      <TextBlock Text="GitHub compila su versión solo. Esto es por si algún día falla: elige su PERFIL-WISKY y se compila en tu PC. Después dile a Claude «publica Wisky»." TextWrapping="Wrap" Margin="0,0,0,10"/>
      <WrapPanel Margin="-4,0">
        $(Boton 'bAmigoPerfil' '&#xE8E5;' 'Usar su perfil')
        $(Boton 'bAmigoRar' '&#xE7B8;' 'Rehacer el paquete')
      </WrapPanel>
    </StackPanel>
  </Border>
"@
}
$extraHerrAmigo = ''
if ($equipo -eq 'amigo') {
    $extraHerrAmigo = @"
  $(Seccion 'Informes a tu colega')
  $(Tarjeta-Inicio)
    <StackPanel>
      $(Interruptor 'chkInformes' 'Enviar un informe al terminar cada partida' 'El resumen y el registro van a su canal de Discord, para que pueda ajustarte WISKY')
      <TextBlock x:Name="infTexto" FontSize="13" Foreground="{StaticResource Gris}" TextWrapping="Wrap" Margin="0,4,0,8"/>
      <WrapPanel Margin="-4,0">
        $(Boton 'bInfPegar' '&#xE77F;' 'Pegar enlace' 'Copia antes el enlace de Discord que te pasó tu colega')
        $(Boton 'bInfEnviar' '&#xE724;' 'Enviar informe ahora')
      </WrapPanel>
    </StackPanel>
  </Border>
"@
}
$pagHerr = @"
<ScrollViewer x:Name="pagHerr" VerticalScrollBarVisibility="Auto" Visibility="Collapsed">
<StackPanel Margin="0,0,14,0">
  $(Seccion 'Actualizaciones')
  $(Tarjeta-Inicio)
    <Grid>
      <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
      <TextBlock x:Name="actTexto" Text="Tienes VODKA $versionVodka. Mira si ha salido una versión nueva." TextWrapping="Wrap" VerticalAlignment="Center"/>
      $((Boton 'bAct' '&#xE895;' 'Buscar') -replace 'Style=', 'Grid.Column="1" Style=')
    </Grid>
  </Border>
  $(Seccion 'Optimizar para este PC')
  $(Tarjeta-Inicio)
    <StackPanel>
      <TextBlock x:Name="perfTexto" TextWrapping="Wrap"/>
      <TextBlock x:Name="perfNota" FontSize="13" Foreground="{StaticResource Gris}" TextWrapping="Wrap" Margin="0,4,0,8"/>
      <WrapPanel Margin="-4,0">
        $(Boton 'bPerfilar' '&#xE9D9;' 'Empezar el perfilado')
        $(Boton 'bPerfGuia' '&#xE897;' 'Cómo funciona')
      </WrapPanel>
    </StackPanel>
  </Border>
$extraHerr
$extraHerrAmigo
  $(Seccion 'Versión de VODKA')
  $(Tarjeta-Inicio)
    <StackPanel>
      <WrapPanel Margin="-3,0">$chipsVer</WrapPanel>
      <TextBlock x:Name="verNota" FontSize="13" Foreground="{StaticResource Gris}" TextWrapping="Wrap" Margin="0,8,0,0"/>
    </StackPanel>
  </Border>
  $(Seccion 'Automático')
  $(Tarjeta-Inicio)
    <StackPanel>
      $(Interruptor 'chkDiscord' 'Actividad en Discord' 'Mientras juegas sale en tu perfil. Los textos se cambian en discord.ini')
      $(Interruptor 'chkAuto' 'Ajustar los fps solo' 'Si una partida no aguanta los fps elegidos, la siguiente va con menos')
      $(Interruptor 'chkMedir' 'Partida de medición' 'Mide la gráfica en detalle y va más lenta. Solo si te lo pido')
    </StackPanel>
  </Border>
  $(Seccion 'Carpetas y accesos')
  $(Tarjeta-Inicio)
    <WrapPanel Margin="-4,0">
      $(Boton 'bCarpVodka' '&#xE8B7;' "Carpeta de WISKY")
      $(Boton 'bCarpJuego' '&#xE7FC;' 'Carpeta del juego')
      $(Boton 'bLogs' '&#xE9F9;' 'Registros')
      $(Boton 'bAncla' '&#xE718;' 'Poner en el escritorio')
    </WrapPanel>
  </Border>
</StackPanel>
</ScrollViewer>
"@

$pagMods = @"
<ScrollViewer x:Name="pagMods" VerticalScrollBarVisibility="Auto" Visibility="Collapsed">
<StackPanel Margin="0,0,14,0">
  $(Tarjeta-Inicio)
    <StackPanel>
      $(Interruptor 'chkVise' 'VISE, el cargador de mods' 'Si lo apagas, el juego arranca sin ningún mod. Pruébalo si se cierra solo')
      <TextBlock x:Name="viseTexto" FontSize="13" Foreground="{StaticResource Gris}" TextWrapping="Wrap" Margin="0,4,0,0"/>
    </StackPanel>
  </Border>
  <Grid><TextBlock Text="Instalados" $letraT FontSize="21" FontWeight="SemiBold" Margin="2,4,0,8"/><TextBlock x:Name="modsCuenta" FontSize="13" Foreground="{StaticResource Gris}" HorizontalAlignment="Right" VerticalAlignment="Center"/></Grid>
  $(Tarjeta-Inicio)
    <StackPanel x:Name="listaMods"/>
  </Border>
  $(Seccion 'Añadir')
  $(Tarjeta-Inicio)
    <StackPanel>
      <TextBlock Text="Elige un .asi, .luau o .dll, o un .zip o .rar con todo: cada archivo se coloca solo en su sitio." TextWrapping="Wrap" Margin="0,0,0,10"/>
      <WrapPanel Margin="-4,0">
        $(Boton 'bInstalarMod' '&#xE896;' 'Instalar mod')
        $(Boton 'bCarpMods' '&#xE8B7;' 'Abrir la carpeta')
        $(Boton 'bModsAct' '&#xE72C;' 'Actualizar la lista')
      </WrapPanel>
    </StackPanel>
  </Border>
</StackPanel>
</ScrollViewer>
"@

$altoPortada = 304; $altoFranja = 116
$cuerpo = @"
<Grid>
  <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="*"/><RowDefinition Height="38"/></Grid.RowDefinitions>
  <Grid x:Name="lateral" Height="$altoPortada" ClipToBounds="True" Background="#1A1426">
    <Border x:Name="escena" Height="330" VerticalAlignment="Top"/>
    <Rectangle><Rectangle.Fill><LinearGradientBrush StartPoint="0,0" EndPoint="1,0"><GradientStop Color="#A61A1030" Offset="0"/><GradientStop Color="#661A1030" Offset="0.34"/><GradientStop Color="#001A1030" Offset="0.62"/></LinearGradientBrush></Rectangle.Fill></Rectangle>
    <Rectangle Height="90" VerticalAlignment="Top"><Rectangle.Fill><LinearGradientBrush StartPoint="0,0" EndPoint="0,1"><GradientStop Color="#A61A1030" Offset="0"/><GradientStop Color="#001A1030" Offset="1"/></LinearGradientBrush></Rectangle.Fill></Rectangle>
    <Rectangle x:Name="velo" Fill="#8C1A1030" Opacity="0"/>
    <TextBlock x:Name="tituloPag" $letraT FontSize="40" FontWeight="SemiBold" VerticalAlignment="Bottom" Margin="36,0,0,10" Opacity="0" IsHitTestVisible="False"/>
    <Grid x:Name="portada" VerticalAlignment="Bottom" Margin="36,0,36,24">
      <StackPanel HorizontalAlignment="Left" IsHitTestVisible="False">
        <StackPanel Orientation="Horizontal">
          <TextBlock x:Name="horasNum" Text="0" $letraT FontSize="108" FontWeight="Bold" LineHeight="96" LineStackingStrategy="BlockLineHeight"/>
          <TextBlock x:Name="horasUni" Text="h" $letraT FontSize="44" FontWeight="SemiBold" VerticalAlignment="Bottom" Margin="8,0,0,8"/>
          <TextBlock x:Name="horasMin" $letraT FontSize="108" FontWeight="Bold" LineHeight="96" LineStackingStrategy="BlockLineHeight" Margin="18,0,0,0"/>
          <TextBlock x:Name="horasMinUni" $letraT FontSize="44" FontWeight="SemiBold" VerticalAlignment="Bottom" Margin="8,0,0,8"/>
        </StackPanel>
        <TextBlock x:Name="horasPie" FontSize="17" FontWeight="Medium" Margin="4,2,0,0"/>
      </StackPanel>
      <StackPanel HorizontalAlignment="Right" VerticalAlignment="Bottom" Width="270">
        <Button x:Name="jugar" Style="{StaticResource Principal}">
          <StackPanel Orientation="Horizontal">
            <TextBlock Text="&#xF5B0;" $ico FontSize="19" VerticalAlignment="Center" Margin="0,2,12,0"/>
            <TextBlock x:Name="jugarTexto" Text="Jugar" $letraT FontSize="32" VerticalAlignment="Center"/>
          </StackPanel>
        </Button>
      </StackPanel>
    </Grid>
    <StackPanel Orientation="Horizontal" VerticalAlignment="Top" HorizontalAlignment="Left" Margin="36,10,0,0">
      <TextBlock Text="WISKY" $letraT FontSize="30" FontWeight="Bold" Foreground="{StaticResource Acento}" VerticalAlignment="Center" IsHitTestVisible="False"/>
      <TextBlock Text="$amigo" $letraT FontSize="30" FontWeight="Medium" VerticalAlignment="Center" Margin="8,0,0,0" IsHitTestVisible="False"/>
      <StackPanel Orientation="Horizontal" Margin="40,3,0,0">
        $(Nav 'navJugar' 'Jugar' '1')
        $(Nav 'navGraficos' 'Gráficos' '2')
        $(Nav 'navStats' 'Estadísticas' '3')
        $(Nav 'navPartidas' 'Partidas' '4')
        $(Nav 'navMods' 'Mods' '5')
        $(Nav 'navHerr' 'Herramientas' '6')
      </StackPanel>
    </StackPanel>
  </Grid>
  <Grid Grid.Row="1" Margin="36,18,22,0">
    <Grid Margin="0,0,14,0">$pagJugar</Grid>
    $pagGraficos
    $pagStats
    <Grid Margin="0,0,14,0">$pagPartidas</Grid>
    $pagMods
    $pagHerr
  </Grid>
  <Grid Grid.Row="2" Background="#150F20">
    <StackPanel Orientation="Horizontal" VerticalAlignment="Center" Margin="36,0,0,0">
      <Ellipse x:Name="punto" Width="9" Height="9" Fill="#5FD6A2" Margin="0,1,10,0" VerticalAlignment="Center"/>
      <TextBlock x:Name="pastilla" Text="Listo" FontSize="13" FontWeight="SemiBold" Margin="0,0,10,0"/>
      <TextBlock x:Name="estado" FontSize="13" Foreground="{StaticResource Gris}" MaxWidth="640" TextTrimming="CharacterEllipsis"/>
    </StackPanel>
    <TextBlock x:Name="version" FontSize="13" Foreground="{StaticResource Gris}" HorizontalAlignment="Right" VerticalAlignment="Center" Margin="0,0,36,0"/>
  </Grid>
</Grid>
"@

function Rellenar-Partidas {
    $script:c.listaPartidas.Items.Clear()
    $gris = [Windows.Media.BrushConverter]::new().ConvertFromString('#B7A7C6')
    $lista = @(Leer-Partidas)
    foreach ($p in $lista) {
        $sp = New-Object System.Windows.Controls.StackPanel
        $sp.Margin = '6,3'
        $t1 = New-Object System.Windows.Controls.TextBlock; $t1.Text = [string]$p.Nombre; $t1.FontWeight = 'SemiBold'
        $t2 = New-Object System.Windows.Controls.TextBlock; $t2.Text = [string]$p.Detalle; $t2.FontSize = 13; $t2.Foreground = $gris
        [void]$sp.Children.Add($t1); [void]$sp.Children.Add($t2)
        [void]$script:c.listaPartidas.Items.Add($sp)
    }
    if ($lista.Count -eq 0) {
        $t = New-Object System.Windows.Controls.TextBlock; $t.Text = 'Aún no hay partidas guardadas. Cuando guardes en el juego saldrán aquí.'; $t.Foreground = $gris; $t.Margin = '6,3'
        [void]$script:c.listaPartidas.Items.Add($t)
    }
    $n = @(Get-ChildItem -LiteralPath $copiasDir -Directory -ErrorAction SilentlyContinue).Count
    $script:c.copias.Text = $(if ($n -eq 1) { '1 copia guardada' } else { "$n copias guardadas" })
}

# ------------------------------------------------------------------------------------------------ graficas y horas
$nsX = 'xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"'
function Xaml-De([string]$x) { return [Windows.Markup.XamlReader]::Parse($x) }

function Barra-Xaml([double]$parte, [int]$alto = 6, [string]$color = '#FFB13D') {
    $a = [Math]::Max(0.0, [Math]::Min(1.0, $parte)).ToString('0.####', $inv); $b = [Math]::Max(0.0, 1 - $parte).ToString('0.####', $inv); $r = $alto / 2
    return "<Grid $nsX Height=`"$alto`"><Border CornerRadius=`"$($r.ToString($inv))`" Background=`"#43345F`"/><Grid><Grid.ColumnDefinitions><ColumnDefinition Width=`"$a*`"/><ColumnDefinition Width=`"$b*`"/></Grid.ColumnDefinitions><Border CornerRadius=`"$($r.ToString($inv))`" Background=`"$color`"/></Grid></Grid>"
}

# Fps de la partida a lo largo del tiempo, con la linea del limite. Va del peor momento al limite, asi que lleva sus cifras.
function Grafica-Fps($serie, $cap, [int]$W = 368, [int]$H = 110) {
    $s = @($serie); if ($s.Count -lt 2) { return $null }
    $min = [double](($s | Measure-Object -Minimum).Minimum); $max = [double](($s | Measure-Object -Maximum).Maximum)
    if ($cap -and $cap -gt $max) { $max = [double]$cap }
    $base = [Math]::Max(0.0, $min - [Math]::Max(2.0, ($max - $min) * 0.35)); $tope = $max + ($max - $base) * 0.08
    $alt = { param($v) N ($H - ($v - $base) / ($tope - $base) * $H) }
    $p = ''
    for ($i = 0; $i -lt $s.Count; $i++) { $p += "$(if ($i) { 'L' } else { 'M' })$(N ($i * $W / ($s.Count - 1))),$(& $alt $s[$i]) " }
    $lim = if ($cap) { "<Path Data=`"M0,$(& $alt $cap) H$W`" Stroke=`"#B7A7C6`" StrokeThickness=`"1`" StrokeDashArray=`"3,4`" Opacity=`"0.8`"/>" } else { '' }
    return "<Grid $nsX><Grid.RowDefinitions><RowDefinition Height=`"*`"/><RowDefinition Height=`"Auto`"/></Grid.RowDefinitions><Viewbox Stretch=`"Fill`"><Canvas Width=`"$W`" Height=`"$H`"><Path Data=`"$p L$W,$H L0,$H z`"><Path.Fill><LinearGradientBrush StartPoint=`"0,0`" EndPoint=`"0,1`"><GradientStop Color=`"#4DFFB13D`" Offset=`"0`"/><GradientStop Color=`"#00FFB13D`" Offset=`"1`"/></LinearGradientBrush></Path.Fill></Path>$lim<Path Data=`"$p`" Stroke=`"#FFB13D`" StrokeThickness=`"2`" StrokeLineJoin=`"Round`"/></Canvas></Viewbox>" +
        "<TextBlock Grid.Row=`"1`" FontSize=`"13`" Foreground=`"#B7A7C6`" Text=`"$(if ($cap) { "Límite $cap fps, " })peor momento $('{0:N0}' -f $min)`"/></Grid>"
}

# Barras por dia. Cada una dice su dia y sus horas al pasar el raton.
function Grafica-Dias([datetime]$desde, [int]$dias, [switch]$Letras) {
    $seg = @(); for ($i = 0; $i -lt $dias; $i++) { $seg += (Seg-Dia $desde.AddDays($i)) }
    $max = [Math]::Max(3600, [double](($seg | Measure-Object -Maximum).Maximum))
    $x = "<UniformGrid $nsX Rows=`"1`" Columns=`"$dias`">"
    for ($i = 0; $i -lt $dias; $i++) {
        $d = $desde.AddDays($i); $hoy = ($d.Date -eq (Get-Date).Date); $f = $seg[$i] / $max
        $col = $(if ($hoy) { '#FFB13D' } else { '#B06A7E' })
        $tip = Texto-Xml ('{0:dddd d MMMM}: {1}' -f $d, $(if ($seg[$i]) { Duracion $seg[$i] } else { 'sin jugar' }))
        $arr = [Math]::Max(0.0, 1 - $f).ToString('0.####', $inv); $aba = $f.ToString('0.####', $inv)
        $pie = if ($Letras) { "<TextBlock Text=`"$(('D', 'L', 'M', 'X', 'J', 'V', 'S')[[int]$d.DayOfWeek])`" FontSize=`"13`" HorizontalAlignment=`"Center`" Margin=`"0,5,0,0`" Foreground=`"$(if ($hoy) { '#FFB13D' } else { '#B7A7C6' })`" FontWeight=`"$(if ($hoy) { 'Bold' } else { 'Normal' })`"/>" }
               elseif ($i % 5 -eq 4 -or $i -eq 0) { "<TextBlock Text=`"$($d.Day)`" FontSize=`"12`" HorizontalAlignment=`"Center`" Margin=`"0,5,0,0`" Foreground=`"#B7A7C6`"/>" } else { '<TextBlock Text=" " FontSize="12" Margin="0,5,0,0"/>' }
        $x += "<Grid Background=`"Transparent`" ToolTip=`"$tip`" ToolTipService.InitialShowDelay=`"150`"><Grid.RowDefinitions><RowDefinition Height=`"*`"/><RowDefinition Height=`"Auto`"/></Grid.RowDefinitions><Grid Margin=`"$(if ($Letras) { 7 } else { 3 }),0`"><Border Height=`"3`" VerticalAlignment=`"Bottom`" CornerRadius=`"1.5`" Background=`"#43345F`"/>"
        if ($seg[$i]) { $x += "<Grid><Grid.RowDefinitions><RowDefinition Height=`"$arr*`"/><RowDefinition Height=`"$aba*`" MinHeight=`"5`"/></Grid.RowDefinitions><Border Grid.Row=`"1`" CornerRadius=`"3`" Background=`"$col`"/></Grid>" }
        $x += "</Grid><Grid Grid.Row=`"1`">$pie</Grid></Grid>"
    }
    return $x + '</UniformGrid>'
}

function Poner-Horas([long]$seg, [string]$pie) {
    $h = [long][Math]::Floor($seg / 3600); $m = [long][Math]::Floor(($seg % 3600) / 60); $c = $script:c
    if ($h -gt 0) { $c.horasNum.Text = "$h"; $c.horasUni.Text = 'h'; $c.horasMin.Text = "$m"; $c.horasMinUni.Text = 'min' }
    else { $c.horasNum.Text = "$m"; $c.horasUni.Text = 'min'; $c.horasMin.Text = ''; $c.horasMinUni.Text = '' }
    $c.horasPie.Text = $pie
}

function Pintar-Horas {
    $c = $script:c; $t = Totales
    if (-not $script:juego) {
        $pie = if ($t.Partidas -eq 0) { 'Juega tu primera partida y empieza a contar.' }
               elseif ($t.Hoy) { "jugadas, $(Duracion $t.Hoy) de ellas hoy" } else { "jugadas en $($t.Partidas) $(if ($t.Partidas -eq 1) { 'partida' } else { 'partidas' })" }
        if ($t.Racha -ge 2) { $pie += ". Llevas $($t.Racha) días seguidos" }
        Poner-Horas $t.Total $pie
    }
    $c.semTotal.Text = $(if ($t.Semana) { Duracion $t.Semana } else { 'sin jugar' })
    $c.semGrafica.Child = Xaml-De (Grafica-Dias $t.Lunes 7 -Letras)
    $sig = @(Objetivos | Where-Object { -not $_.Hecho } | Sort-Object @{ Expression = { $_.Lleva -eq 'Pendiente' } }, @{ Expression = 'Parte'; Descending = $true }, Meta) | Select-Object -First 1
    if ($sig) { $c.metaNombre.Text = $sig.Nombre; $c.metaNombre.ToolTip = $sig.Que; $c.metaLleva.Text = $sig.Lleva; $c.metaBarra.Child = Xaml-De (Barra-Xaml $sig.Parte) }
    else { $c.metaNombre.Text = 'Todos los objetivos, conseguidos'; $c.metaLleva.Text = ''; $c.metaBarra.Child = Xaml-De (Barra-Xaml 1) }
    $script:statsHechas = $false
}

function Fila-Stats($a) {
    $color = if ($null -eq $a.AlLimite -or $a.AlLimite -ge 0.95) { '#5FD6A2' } elseif ($a.AlLimite -ge 0.85) { '#FFD166' } else { '#FF7A6B' }
    $cel = { param($col, $v, $n) "<StackPanel Grid.Column=`"$col`" VerticalAlignment=`"Center`"><TextBlock Text=`"$v`" FontWeight=`"SemiBold`"/><TextBlock Text=`"$n`" FontSize=`"13`" Foreground=`"#B7A7C6`"/></StackPanel>" }
    $xaml = @"
<Border $nsX CornerRadius="10" Background="#241B33" Padding="20,10" Margin="0,0,0,6">
  <Grid>
    <Grid.ColumnDefinitions>
      <ColumnDefinition Width="1.5*"/><ColumnDefinition Width="1.1*"/><ColumnDefinition Width="*"/><ColumnDefinition Width="2*"/><ColumnDefinition Width="*"/><ColumnDefinition Width="0.7*"/>
    </Grid.ColumnDefinitions>
    $(& $cel 0 (Texto-Xml ('{0:dddd d MMM}' -f $a.Inicio)) ('a las {0:H:mm}' -f $a.Inicio))
    $(& $cel 1 (Duracion $a.Seg) 'jugando')
    $(& $cel 2 $(if ($null -ne $a.Media) { '{0:N1} fps' -f $a.Media } else { 'Solo menús' }) $(if ($a.Cap) { "límite $($a.Cap)" } else { 'sin límite' }))
    <StackPanel Grid.Column="3" VerticalAlignment="Center" Margin="0,0,40,0">
      <TextBlock Text="$(if ($null -ne $a.AlLimite) { '{0:P0} del tiempo al límite' -f $a.AlLimite } else { 'Sin datos de fps' })" FontWeight="SemiBold" Margin="0,0,0,6"/>
      $(if ($null -ne $a.AlLimite) { Barra-Xaml $a.AlLimite 5 $color } else { '' })
    </StackPanel>
    $(& $cel 4 $(if ($a.P95) { '{0:N1} ms' -f $a.P95 } else { '–' }) 'regularidad')
    $(& $cel 5 "$($a.Tirones)" $(if ($a.Tirones -eq 1) { 'tirón' } else { 'tirones' }))
  </Grid>
</Border>
"@
    return Xaml-De $xaml
}

function Rellenar-Stats {
    $c = $script:c; $t = Totales
    $dias = { param($n) "$n $(if ($n -eq 1) { 'día' } else { 'días' })" }
    $c.totHoras.Text = Duracion $t.Total; $c.totPartidas.Text = "$($t.Partidas)"
    $c.totRacha.Text = & $dias $t.Racha; $c.totMejor.Text = & $dias $t.MejorRacha; $c.totLarga.Text = Duracion $t.Larga
    $desde = (Get-Date).Date.AddDays(-29)
    $mes = Seg-Entre $desde $desde.AddDays(30)
    $c.mesTotal.Text = $(if ($mes) { "$(Duracion $mes), unos $([int][Math]::Round($mes / 1800)) min al día" } else { 'sin jugar' })
    $c.mesGrafica.Child = Xaml-De (Grafica-Dias $desde 30)
    $obj = @(Objetivos); $c.listaObj.Children.Clear()
    $c.objCuenta.Text = "$(@($obj | Where-Object Hecho).Count) de $($obj.Count)"
    foreach ($o in $obj) {
        $x = "<Border $nsX CornerRadius=`"10`" Margin=`"5`" Padding=`"16,12`" Background=`"$(if ($o.Hecho) { '#3A2838' } else { '#241B33' })`"><StackPanel>" +
            "<Grid><TextBlock Text=`"$(Texto-Xml $o.Nombre)`" FontWeight=`"SemiBold`" Foreground=`"$(if ($o.Hecho) { '#FFB13D' } else { '#FFF3E0' })`"/>" +
            $(if ($o.Hecho) { "<TextBlock Text=`"&#xE73E;`" $ico FontSize=`"14`" HorizontalAlignment=`"Right`" VerticalAlignment=`"Center`" Foreground=`"#FFB13D`"/>" } else { '' }) + '</Grid>' +
            "<TextBlock Text=`"$(Texto-Xml $o.Que)`" FontSize=`"13`" Foreground=`"#B7A7C6`" TextWrapping=`"Wrap`" Margin=`"0,1,0,9`"/>" + (Barra-Xaml $o.Parte 5) +
            "<TextBlock Text=`"$(Texto-Xml $o.Lleva)`" FontSize=`"13`" Foreground=`"#B7A7C6`" Margin=`"0,5,0,0`"/></StackPanel></Border>"
        [void]$c.listaObj.Children.Add((Xaml-De $x))
    }
    $c.listaStats.Children.Clear()
    foreach ($a in @($script:historial | Select-Object -First 25)) { [void]$c.listaStats.Children.Add((Fila-Stats $a)) }
    $c.statsEstado.Text = $(if ($t.Partidas -eq 0) { 'Todavía no hay partidas apuntadas. Al cerrar el juego, la partida aparece aquí sola.' }
        else { "Se cuenta desde el $('{0:d \d\e MMMM}' -f $t.Desde), la partida más antigua que había en los registros. Las de menos de un minuto no cuentan." })
}

function Pintar-Ultima {
    if (-not $script:ultima) { try { $script:ultima = Analizar-Log $logPath } catch { $script:ultima = $null } }
    $a = $script:ultima; $c = $script:c
    if (-not $a -or $null -eq $a.Media) {
        $c.ultFecha.Text = ''
        $c.ultGrafica.Child = Xaml-De "<TextBlock $nsX Text=`"Aquí verás cómo ha ido cada partida: los fps minuto a minuto, los tirones y si aguantó el límite.`" TextWrapping=`"Wrap`" Foreground=`"#B7A7C6`" VerticalAlignment=`"Center`"/>"
        return
    }
    $c.ultFecha.Text = ('{0:dddd} a las {0:H:mm}, {1}{2}' -f $a.Inicio, (Duracion $a.Seg), $(if ($a.Generador) { " con $($a.Generador)" }))
    $g = Grafica-Fps $a.Serie $a.Cap
    $c.ultGrafica.Child = $(if ($g) { Xaml-De $g } else { $null })
    $c.ultFps.Text = '{0:N1}' -f $a.Media
    $c.ultClav.Text = $(if ($null -ne $a.AlLimite) { '{0:P0}' -f $a.AlLimite } else { '–' })
    $c.ultReg.Text = $(if ($a.P95) { '{0:N1} ms' -f $a.P95 } else { '–' })
    $c.ultTir.Text = "$($a.Tirones)"
}

# Apunta en segundo plano los logs que falten (la primera vez pueden ser quince).
$leerLogs = {
    param($rutas, $codigo)
    $ErrorActionPreference = 'Stop'; $inv = [Globalization.CultureInfo]::InvariantCulture
    . ([scriptblock]::Create($codigo))
    $r = @(); $mal = @()
    foreach ($f in $rutas) { try { $a = Analizar-Log $f; if ($a) { $r += $a } } catch { $mal += "$f" } }
    [pscustomobject]@{ Partidas = $r; Mal = $mal }
}
function Importar-Logs {
    $faltan = @(Logs-Sin-Apuntar)
    if ($faltan.Count -eq 0) { return }
    if ($faltan.Count -gt 1) { $script:c.horasPie.Text = "Contando tus horas en $($faltan.Count) registros..." }
    $codigo = "function Mediana {${function:Mediana}}`nfunction Analizar-Log {${function:Analizar-Log}}"
    En-Fondo $leerLogs (@(, $faltan) + $codigo) {
        param($r, $err)
        if ($r) { Apuntar-Partidas $r.Partidas }
        Pintar-Horas
        if ($script:c.pagStats.Visibility -eq 'Visible') { $script:statsHechas = $true; Rellenar-Stats }
    }
}

# Tarjeta para compartir: se dibuja aparte, a doble tamano, y va al portapapeles.
function Tarjeta-Imagen {
    $t = Totales; $h = [long][Math]::Floor($t.Total / 3600); $m = [long][Math]::Floor(($t.Total % 3600) / 60)
    $grande = $(if ($h) { "$h h $m min" } else { "$m min" })
    $dato = { param($v, $n) "<StackPanel Margin=`"0,0,40,0`"><TextBlock Text=`"$v`" $letraT FontSize=`"34`" FontWeight=`"SemiBold`"/><TextBlock Text=`"$n`" FontSize=`"15`" Foreground=`"#E6FFF3E0`"/></StackPanel>" }
    $esc = (Escena-Xaml (Hora-Escena)) -replace ' xmlns(:x)?="[^"]*"', '' -replace 'x:Name="coche"', ''
    $obj = @(Objetivos)
    $el = Xaml-De @"
<Grid $nsX Width="900" Height="430" Background="#1A1426" TextElement.FontFamily="$fuente" TextElement.Foreground="#FFF3E0">
  <Border Height="330" Width="1112" VerticalAlignment="Top" HorizontalAlignment="Right">$esc</Border>
  <Rectangle><Rectangle.Fill><LinearGradientBrush StartPoint="0,0" EndPoint="1,0"><GradientStop Color="#B31A1030" Offset="0"/><GradientStop Color="#001A1030" Offset="0.7"/></LinearGradientBrush></Rectangle.Fill></Rectangle>
  <TextBlock Text="$nombreApp" $letraT FontSize="34" FontWeight="Bold" Foreground="#FFB13D" Margin="40,28,0,0"/>
  <StackPanel VerticalAlignment="Bottom" Margin="40,0,0,128"><TextBlock Text="$grande" $letraT FontSize="104" FontWeight="Bold" LineHeight="96" LineStackingStrategy="BlockLineHeight"/><TextBlock Text="jugadas" FontSize="20" FontWeight="Medium" Margin="4,2,0,0"/></StackPanel>
  <Border VerticalAlignment="Bottom" Height="100" Background="#1A1426"><StackPanel Orientation="Horizontal" VerticalAlignment="Center" Margin="40,0,0,0">
    $(& $dato $t.Partidas 'partidas')$(& $dato "$($t.MejorRacha) días" 'mejor racha')$(& $dato (Duracion $t.Larga) 'la más larga')$(& $dato "$(@($obj | Where-Object Hecho).Count) de $($obj.Count)" 'objetivos')
  </StackPanel></Border>
</Grid>
"@
    return Foto $el 900 430
}
function Foto($el, [int]$W, [int]$H) {
    $el.Measure((New-Object Windows.Size($W, $H))); $el.Arrange((New-Object Windows.Rect(0, 0, $W, $H))); $el.UpdateLayout()
    $b = New-Object System.Windows.Media.Imaging.RenderTargetBitmap(($W * 2), ($H * 2), 192, 192, [System.Windows.Media.PixelFormats]::Pbgra32)
    $b.Render($el)
    return $b
}

$titulos = @{ pagJugar = ''; pagGraficos = 'Gráficos'; pagStats = 'Estadísticas'; pagPartidas = 'Partidas guardadas'; pagMods = 'Mods'; pagHerr = 'Herramientas' }
function Mostrar-Pagina([string]$nombre) {
    $c = $script:c
    foreach ($p in 'pagJugar', 'pagGraficos', 'pagStats', 'pagPartidas', 'pagMods', 'pagHerr') { $c[$p].Visibility = $(if ($p -eq $nombre) { 'Visible' } else { 'Collapsed' }) }
    # La portada se recoge en una franja al salir de Jugar.
    $grande = ($nombre -eq 'pagJugar')
    $alto = [double]$(if ($grande) { $altoPortada } else { $altoFranja }); $sube = [double]$(if ($grande) { 0 } else { -152 })
    $c.tituloPag.Text = $titulos[$nombre]; $c.tituloPag.Opacity = $(if ($grande) { 0 } else { 1 })
    $c.velo.Opacity = $(if ($grande) { 0 } else { 1 })
    $c.portada.Visibility = $(if ($grande) { 'Visible' } else { 'Collapsed' })
    if ($animar -and -not $prueba -and $script:win.IsVisible) {
        $dur = [Windows.Duration][TimeSpan]::FromMilliseconds(260)
        $e = New-Object System.Windows.Media.Animation.CubicEase
        $a = New-Object System.Windows.Media.Animation.DoubleAnimation($alto, $dur); $a.EasingFunction = $e
        $b = New-Object System.Windows.Media.Animation.ThicknessAnimation((New-Object Windows.Thickness(0, $sube, 0, 0)), $dur); $b.EasingFunction = $e
        $c.lateral.BeginAnimation([Windows.FrameworkElement]::HeightProperty, $a)
        $c.escena.BeginAnimation([Windows.FrameworkElement]::MarginProperty, $b)
    } else {
        $c.lateral.BeginAnimation([Windows.FrameworkElement]::HeightProperty, $null); $c.escena.BeginAnimation([Windows.FrameworkElement]::MarginProperty, $null)
        $c.lateral.Height = $alto; $c.escena.Margin = New-Object Windows.Thickness(0, $sube, 0, 0)
    }
    if ($nombre -eq 'pagStats' -and -not $script:statsHechas) { $script:statsHechas = $true; try { Rellenar-Stats } catch { $c.statsEstado.Text = "No se pudieron leer: $($_.Exception.Message)" } }
    if ($nombre -eq 'pagMods') { try { Rellenar-Mods } catch { $c.modsEstado.Text = "No se pudieron leer: $($_.Exception.Message)" } }
    if ($nombre -eq 'pagPartidas') { try { Rellenar-Partidas } catch { $c.estadoP.Text = "No se pudieron leer: $($_.Exception.Message)" } }
    if ($nombre -eq 'pagHerr' -and -not $script:verHecha) { $script:verHecha = $true; Marcar-Version }
}


# Fotos de las paginas, para revisar el aspecto sin abrir la ventana.
function Capturar([string]$carpeta) {
    New-Item -ItemType Directory -Force $carpeta | Out-Null
    $guarda = { param($img, $n) $e = New-Object System.Windows.Media.Imaging.PngBitmapEncoder; $e.Frames.Add([System.Windows.Media.Imaging.BitmapFrame]::Create($img)); $s = [IO.File]::Create((Join-Path $carpeta "$n.png")); try { $e.Save($s) } finally { $s.Close() } }
    $raiz = $script:win.Content; $script:win.Content = $null; $raiz.Resources = $script:win.Resources
    $raiz.SetValue([Windows.Documents.TextElement]::FontFamilyProperty, $script:win.FontFamily)
    $raiz.SetValue([Windows.Documents.TextElement]::FontSizeProperty, $script:win.FontSize)
    $raiz.SetValue([Windows.Documents.TextElement]::ForegroundProperty, $script:win.Foreground)
    foreach ($p in @('pagJugar', 'navJugar'), @('pagGraficos', 'navGraficos'), @('pagStats', 'navStats'), @('pagPartidas', 'navPartidas'), @('pagMods', 'navMods'), @('pagHerr', 'navHerr')) {
        $script:c[$p[1]].IsChecked = $true
        $raiz.Measure((New-Object Windows.Size(1140, 760))); $raiz.Arrange((New-Object Windows.Rect(0, 0, 1140, 760))); $raiz.UpdateLayout()
        $script:win.Dispatcher.Invoke([Action] {}, [Windows.Threading.DispatcherPriority]::ApplicationIdle)
        & $guarda (Foto $raiz 1140 760) $p[0]
        $el = $script:c[$p[0]]
        if ($el -is [Windows.Controls.ScrollViewer] -and $el.ScrollableHeight -gt 5) { $k = 1
            for ($y = 480; $y -lt $el.ScrollableHeight + 480; $y += 480) { $el.ScrollToVerticalOffset($y); $el.UpdateLayout(); & $guarda (Foto $raiz 1140 760) "$($p[0])-$k"; $k++ } }
    }
    & $guarda (Tarjeta-Imagen) 'tarjeta'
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
    if (-not $prueba) {
        try { Poner-Lanzador } catch {}
        $anfitrion = ''
        try { $anfitrion = [Diagnostics.Process]::GetCurrentProcess().MainModule.FileName } catch {}
        if ($anfitrion -eq (Join-Path $aqui 'VODKA.exe') -and (Test-Path -LiteralPath $exeLanzador)) {
            Start-Process -FilePath $exeLanzador -WorkingDirectory $aqui
            return
        }
        try { Migrar-Nombre } catch {}
    }
    $cfg = Leer-Config
    $win = Nueva-Ventana $nombreApp $cuerpo 1140 760 -Entera
    $script:win = $win
    $c = @{}
    $nombres = @('version', 'pastilla', 'punto', 'estado', 'pantalla', 'menos', 'mas', 'numFps', 'consejo', 'chkFg', 'chkCerrar',
                 'chkContador', 'chkMedir', 'chkAuto', 'chkDiscord', 'jugar', 'jugarTexto', 'ultFecha', 'ultFps', 'ultClav', 'ultReg', 'ultTir',
                 'pagJugar', 'pagGraficos', 'pagStats', 'pagPartidas', 'pagHerr', 'pagMods', 'navMods', 'chkVise', 'viseTexto', 'modsCuenta', 'listaMods', 'bInstalarMod', 'bCarpMods', 'bModsAct', 'navJugar', 'navGraficos', 'navStats', 'navPartidas', 'navHerr',
                 'listaStats', 'statsEstado', 'bStatsAct', 'listaPartidas', 'copias', 'bCopia', 'bRest',
                 'escena', 'velo', 'tituloPag', 'portada', 'horasNum', 'horasUni', 'horasMin', 'horasMinUni', 'horasPie', 'ultGrafica', 'semTotal', 'semGrafica', 'metaNombre', 'metaLleva', 'metaBarra',
                 'totHoras', 'totPartidas', 'totRacha', 'totMejor', 'totLarga', 'bCompartir', 'mesTotal', 'mesGrafica', 'objCuenta', 'listaObj',
                 'bCarpCopias', 'verNota', 'bCarpVodka', 'bCarpJuego', 'bLogs', 'bAncla', 'actTexto', 'bAct', 'lateral', 'perfTexto', 'perfNota', 'bPerfilar', 'bPerfGuia')
    for ($k = 0; $k -lt $versiones.Count; $k++) { $nombres += "ver$k" }
    if ($equipo -eq 'mio') { $nombres += 'bAmigoPerfil', 'bAmigoRar' }
    if ($equipo -eq 'amigo') { $nombres += 'chkInformes', 'infTexto', 'bInfPegar', 'bInfEnviar' }
    for ($j = 0; $j -lt $presupuestos.Count; $j++) { $nombres += "pr$j" }
    foreach ($n in $nombres) {
        $el = $win.FindName($n)
        if ($null -eq $el) { throw "Falta el elemento $n en la ventana" }
        $c[$n] = $el
    }
    # Lo que va pasando en cada pagina se dice en la barra de abajo, siempre en el mismo sitio.
    foreach ($n in 'graficosEstado', 'estadoP', 'modsEstado', 'herrEstado') { $c[$n] = $c.estado }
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
            Poner-Estado 'Perfilando' '#FFD166' 'Perfilador listo: pulsa Jugar y juega 15-20 min. Cierra el juego desde su ventana.'
        }
    })
    $c.lateral.Add_MouseLeftButtonDown({ try { $script:win.DragMove() } catch {} })

    try { $c.version.Text = "VODKA $versionVodka {0}" -f $(if (Test-Path (Join-Path $binDir 'vodka.exe.pgo')) { "optimizada para $nombrePc" } else { 'oficial' }) } catch { $c.version.Text = "VODKA $versionVodka" }
    if ($equipo -eq 'amigo') {
        $vl = Version-Local
        $c.version.Text = "WISKY $(if ($vl) { $vl } else { '(sin versión)' }) con VODKA $versionVodka"
        $c.actTexto.Text = "Tienes WISKY $vl. Cada vez que abres el lanzador miro si hay una nueva."
        if (-not $prueba) {
            # Accesos con el nombre nuevo y, ya con la ventana a la vista, mirar si hay version nueva.
            $win.Add_ContentRendered({
                try { Buscar-Wisky $true } catch {}
                try { Revisar-InformePendiente } catch {}
                try { Revisar-PerfilPendiente } catch {}
                try { Pedir-Perfil } catch {}
            })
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
            if ($fg) { $script:detalles[$i].Text = '{0} fps, {1} en pantalla' -f $m.Fps, (2 * $m.Fps) }
            else { $script:detalles[$i].Text = '{0} fps' -f $m.Fps }
        }
        $script:c.numFps.Text = "$($script:fps)"
        if ($fg) { $script:c.pantalla.Text = '{0} en pantalla' -f (2 * $script:fps) }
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
            contador = $(if ($script:c.chkContador.IsChecked) { '1' } else { '0' }); autofps = $(if ($script:c.chkAuto.IsChecked) { '1' } else { '0' })
            discord = $(if ($script:c.chkDiscord.IsChecked) { '1' } else { '0' }) }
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
    $c.chkDiscord.IsChecked = ($cfg['discord'] -ne '0')
    $c.chkMedir.IsChecked = $false
    Actualizar-Textos
    Poner-Estado 'Listo' '#5FD6A2' 'Elige cómo jugar y pulsa Jugar.'
    if (Test-Path $script:marcaPgo) { Poner-Estado 'Perfilando' '#FFD166' 'Partida de perfilado: juega 15-20 min y cierra el juego desde su ventana.' }
    Estado-Perfil
    try { Leer-Historial } catch {}
    try { Pintar-Escena } catch {}
    Pintar-Horas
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
            $script:c.modsEstado.Text = 'Instalado: ' + ($hechos -join ', ')
            $null = Aviso ("Mod instalado:`n`n" + ($hechos -join "`n") + "`n`nSe carga en la próxima partida. Si el juego se cierra, desactívalo aquí.")
        } catch { $script:c.modsEstado.Text = "No se pudo instalar: $($_.Exception.Message)"; $null = Aviso "No se pudo instalar: $($_.Exception.Message)" 'Error' }
    })
    $c.navJugar.IsChecked = $true

    foreach ($rb in $radios) { $rb.Add_Checked({ param($s, $e) try { $script:fps = $modos[[int]$s.Tag].Fps; Actualizar-Textos } catch {} }) }
    $c.chkFg.Add_Click({ try { Actualizar-Textos } catch {} })
    $c.menos.Add_Click({ if ($script:fps -gt 20) { $script:fps--; Actualizar-Textos } })
    $c.mas.Add_Click({ if ($script:fps -lt 60) { $script:fps++; Actualizar-Textos } })
    $c.chkAuto.Add_Click({ try { Guardar-Todo } catch {} })
    $c.chkDiscord.Add_Click({ try { Guardar-Todo } catch {} })
    $win.Add_Closed({ try { if ($script:discord) { Discord-Quitar; Start-Sleep -Milliseconds 700 } } catch {} })

    $c.bStatsAct.Add_Click({ try { Leer-Historial; Importar-Logs; Pintar-Horas; $script:statsHechas = $true; Rellenar-Stats; $script:c.estado.Text = 'Estadísticas al día.' } catch { $script:c.estado.Text = "No se pudieron leer: $($_.Exception.Message)" } })
    $c.bCompartir.Add_Click({
        try { [Windows.Clipboard]::SetImage((Tarjeta-Imagen)); $script:c.estado.Text = 'Imagen copiada. Pégala en Discord con Ctrl+V.' }
        catch { $script:c.estado.Text = "No se pudo copiar: $($_.Exception.Message)" }
    })
    # Ctrl+1 a Ctrl+6 cambian de pagina; F5 vuelve a leer las partidas.
    $win.Add_PreviewKeyDown({ param($s, $e)
        try {
            if ("$($e.Key)" -eq 'F5') { $script:c.navStats.IsChecked = $true; $script:c.bStatsAct.RaiseEvent((New-Object Windows.RoutedEventArgs([Windows.Controls.Primitives.ButtonBase]::ClickEvent))); $e.Handled = $true }
            elseif ([Windows.Input.Keyboard]::Modifiers -eq 'Control' -and "$($e.Key)" -match '^(?:D|NumPad)([1-6])$') {
                $script:c[@('navJugar', 'navGraficos', 'navStats', 'navPartidas', 'navMods', 'navHerr')[[int]$Matches[1] - 1]].IsChecked = $true; $e.Handled = $true
            }
        } catch {}
    })
    # La ciudad sigue la hora: se repinta cada diez minutos. El coche solo anda con la ventana delante.
    $script:relojEscena = New-Object System.Windows.Threading.DispatcherTimer
    $script:relojEscena.Interval = [TimeSpan]::FromMinutes(10)
    $script:relojEscena.Add_Tick({ try { if (-not $script:juego) { Pintar-Escena; Pintar-Horas } } catch {} })
    if (-not $prueba) {
        $script:relojEscena.Start()
        $win.Add_Activated({ try { if (-not $script:juego) { Mover-Coche $true } } catch {} })
        $win.Add_Deactivated({ try { Mover-Coche $false } catch {} })
        $win.Add_ContentRendered({ try { Importar-Logs } catch {} })
    }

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
            if ($tag -and $tag -ne "v$versionVodka") {
                $script:c.actTexto.Text = "Ha salido VODKA $tag ($('{0:dd/MM}' -f [datetime]$r.published_at)). $(if ($equipo -eq 'mio') { 'Dímelo y te lo compilo para tu PC con tus arreglos.' } else { 'Díselo a tu colega y te prepara la nueva.' })"
            } else { $script:c.actTexto.Text = "Tienes la última versión ($versionVodka)." }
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
                $null = Aviso 'Conectado. Al terminar cada partida tu colega recibirá un resumen y el log, y cuando hagas el perfilado también ese archivo. Puedes apagarlo cuando quieras con el interruptor.'
                Revisar-PerfilPendiente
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
                $d.Title = 'Elige el PERFIL-WISKY que te mandó tu amigo'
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
    $win.TaskbarItemInfo = New-Object System.Windows.Shell.TaskbarItemInfo
    # Mientras se juega: el tiempo de la partida en la portada y en la barra de tareas (y, si se perfila, cuanto falta).
    # La primera vez con una version nueva VODKA prepara los sombreadores antes de entrar (de 10 minutos para arriba): se sabe
    # que ya se esta en la ciudad cuando el registro habla de imagenes con mas de mil dibujos. El perfilado cuenta desde ahi.
    function Mirar-Entrada {
        if ($script:entro) { return }
        $f = "$logPath.err"
        if (-not (Test-Path -LiteralPath $f)) { return }
        $fs = New-Object System.IO.FileStream($f, [System.IO.FileMode]::Open, [System.IO.FileAccess]::Read, [System.IO.FileShare]'ReadWrite, Delete')
        try {
            if ($fs.Length -lt $script:leido) { $script:leido = 0 }
            [void]$fs.Seek($script:leido, 'Begin')
            $txt = (New-Object System.IO.StreamReader($fs)).ReadToEnd()
            $corte = $txt.LastIndexOf("`n") + 1
            $script:leido += [Text.Encoding]::UTF8.GetByteCount($txt.Substring(0, $corte))
            if ($txt.Substring(0, $corte) -match '\D\d{4,} draws/frame') { $script:entro = Get-Date; $script:minuto = -1 }
        } finally { $fs.Close() }
    }
    function Tiempo-Partida {
        try { Mirar-Entrada } catch {}
        $total = [int][Math]::Floor(((Get-Date) - $script:empezo).TotalMinutes)
        $min = $(if ($script:entro) { [int][Math]::Floor(((Get-Date) - $script:entro).TotalMinutes) } else { $total })
        if ($min -eq $script:minuto) { return }
        $script:minuto = $min
        $d = Duracion ($min * 60)
        $perf = Test-Path $script:marcaPgo
        if (-not $script:entro) {
            Poner-Horas ($min * 60) 'cargando el juego'
            $script:win.Title = $(if ($min -lt 3) { 'Cargando el juego' } else { "Preparando el juego, $d. No lo cierres" })
            if ($min -ge 3) { Poner-Estado 'Preparando' '#FFD166' 'La primera vez con una versión nueva, VODKA prepara los gráficos. Puede tardar más de 15 minutos: no lo cierres.' }
            if ($perf) { $script:win.TaskbarItemInfo.ProgressState = 'Indeterminate' }
            return
        }
        if ($script:c.pastilla.Text -eq 'Preparando') { Poner-Estado 'Jugando' '#FFD166' 'Al cerrar el juego verás aquí el resumen.' }
        $pie = $(if (-not $perf) { "en esta partida. Llevas $(Duracion ((Totales).Total + $total * 60)) en total" } elseif ($min -lt 15) { "de perfilado. Faltan $(15 - $min) min para poder cerrar" } else { 'de perfilado. Ya puedes cerrar el juego cuando quieras' })
        Poner-Horas ($min * 60) $pie
        $script:win.Title = "$d jugando"
        if ($perf) {
            $script:win.TaskbarItemInfo.ProgressState = $(if ($min -lt 15) { 'Paused' } else { 'Normal' })
            $script:win.TaskbarItemInfo.ProgressValue = [Math]::Max(0.02, [Math]::Min(1.0, $min / 15))
        }
    }
    $timer.Add_Tick({
        try { if ($script:juego -and -not $script:juego.HasExited) { Tiempo-Partida; return } } catch {}
        try {
            if ($script:juego -and $script:juego.HasExited) {
                $script:timer.Stop()
                $codigo = $script:juego.ExitCode
                $avisoDiscord = $(if ($script:discord -and -not $script:discord.Puesta) { $script:discord.Estado }); Discord-Quitar
                $script:juego = $null
                $script:win.Title = $nombreApp; $script:win.TaskbarItemInfo.ProgressState = 'None'; $script:relojEscena.Start()
                $script:c.jugar.IsEnabled = $true
                $script:c.jugarTexto.Text = 'Jugar'
                $script:c.pagGraficos.IsEnabled = $true; $script:c.pagHerr.IsEnabled = $true; $script:c.pagMods.IsEnabled = $true
                $script:win.WindowState = 'Normal'
                $script:win.Topmost = $true; [void]$script:win.Activate(); $script:win.Topmost = $false
                $antesObj = @(Objetivos | Where-Object Hecho | ForEach-Object Nombre)
                $resumen = Resumen-Partida
                if ($script:ultima) { try { Apuntar-Partidas $script:ultima } catch {} }
                $nuevosObj = @(Objetivos | Where-Object { $_.Hecho -and $antesObj -notcontains $_.Nombre })
                if ($script:historial.Count) { $resumen += "`r`n`r`nLlevas $(Duracion (Totales).Total) jugadas en total." }
                foreach ($o in $nuevosObj) { $resumen += "`r`nObjetivo conseguido: $($o.Nombre) ($($o.Que.ToLower()))" }
                try { Pintar-Horas; Pintar-Ultima; Pintar-Escena } catch {}
                if ($script:c.pagStats.Visibility -eq 'Visible') { $script:statsHechas = $true; try { Rellenar-Stats } catch {} }
                if ($avisoDiscord) { $resumen += "`r`n`r`nNo salió la actividad en Discord: $avisoDiscord" }
                $significado = Significado-Salida $codigo
                if ($equipo -eq 'amigo') {
                    # Antes del mensaje, para que llegue aunque lo deje abierto.
                    try { if ((Leer-Informes).activo -ne '0') { Enviar-Informe (Cabecera-Fin $codigo $significado) $resumen } } catch {}
                }
                if ($significado) {
                    Poner-Estado 'Cerrado con error' '#FF7A6B' 'La partida terminó con un error.'
                    $null = Aviso ("$significado`n`n$resumen$(Final-Log)$(Pista-Mods)") 'Error'
                } else {
                    Poner-Estado 'Listo' '#5FD6A2' 'Partida terminada.'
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
                if (Test-Path $script:marcaPgo) { Fin-Perfilado }
                Estado-Perfil
            }
        } catch {
            $script:timer.Stop(); $script:c.jugar.IsEnabled = $true; $script:c.jugarTexto.Text = 'Jugar'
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
            try { Discord-Poner } catch {}
            $script:c.jugar.IsEnabled = $false
            $script:c.jugarTexto.Text = 'Jugando'
            $script:empezo = Get-Date; $script:entro = $null; $script:leido = 0; $script:minuto = -1; $script:relojEscena.Stop(); Tiempo-Partida
            $script:c.pagGraficos.IsEnabled = $false; $script:c.pagHerr.IsEnabled = $false; $script:c.pagMods.IsEnabled = $false
            Poner-Estado 'Jugando' '#FFD166' ('{0}, {1} fps. Al cerrar el juego verás aquí el resumen.' -f $m.Titulo, $script:fps)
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
        foreach ($f in @(Logs-Sin-Apuntar)) { $a = Analizar-Log $f; if ($a) { Apuntar-Partidas $a } }
        Pintar-Horas
        foreach ($p in 'pagGraficos', 'pagStats', 'pagPartidas', 'pagMods', 'pagHerr', 'pagJugar') { Mostrar-Pagina $p }
        $res = Resumen-Partida
        $null = Tarjeta-Imagen
        if ($env:LANZADOR_CAPTURA) { Capturar $env:LANZADOR_CAPTURA }
        Set-Content -LiteralPath (Join-Path $aqui 'lanzador-prueba.txt') -Value @('OK', $res, $script:c.statsEstado.Text, $script:c.verNota.Text, "Mods: $($script:c.modsCuenta.Text) / $($script:c.viseTexto.Text)") -Encoding UTF8
        return
    }
    if ($equipo -eq 'mio') {
        # Mira cada 15 s si has descargado el perfil de tu amigo.
        $script:vigilaPerfil = New-Object System.Windows.Threading.DispatcherTimer
        $script:vigilaPerfil.Interval = [TimeSpan]::FromSeconds(15)
        $script:vigilaPerfil.Add_Tick({ try { Buscar-PerfilAmigo } catch {} })
        $win.Add_ContentRendered({ try { Buscar-PerfilAmigo } catch {}; $script:vigilaPerfil.Start() })
    }
    [void]$win.ShowDialog()
} catch {
    if ($prueba) {
        Set-Content -LiteralPath (Join-Path $aqui 'lanzador-prueba.txt') -Value @('ERROR', $_.Exception.ToString(), $_.InvocationInfo.PositionMessage) -Encoding UTF8
        return
    }
    [void][System.Windows.MessageBox]::Show("El lanzador falló: $($_.Exception.Message)", $nombreApp)
}
