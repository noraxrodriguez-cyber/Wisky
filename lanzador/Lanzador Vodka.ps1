# Lanzador de WISKY (VODKA para el amigo; version 3, Claude 21/12). Ventana con menu lateral:
#   Jugar        modo, fps, opciones rapidas y resumen de la ultima partida.
#   Graficos     ajustes del juego (data\7952987A\settings.ini) y memoria de texturas (options.ini).
#   Estadisticas tus ultimas partidas (logs\play.log y logs\anteriores) con sus fps, regularidad y tirones.
#   Partidas     guardados: verlos, copiarlos y volver a una copia.
#   Herramientas version de VODKA (optimizada, sin PGO, oficial), ajuste solo de fps, carpetas, actualizaciones.
# Las opciones de cada partida llegan al juego por user.ps1 (variables LANZADOR_*). Lo elegido se guarda en
# lanzador.ini. Se abre con WISKY.exe (anclable a la barra de tareas) o con "Lanzador Vodka.cmd".
# Con LANZADOR_PRUEBA=1 solo construye las ventanas y escribe el resultado en lanzador-prueba.txt (no se ve nada).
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
$nombreApp = 'VODKA'
$nombrePc = 'tu i7'
$textoMemoria = 'Lo que VODKA reserva en la gráfica para texturas. Auto = el ajuste de VODKA para 8 GB.'
$marcaPerfil = Join-Path $aqui 'bin\pgo-en-curso.txt'
$perfilDir = Join-Path $aqui 'perfil'
$guiaPerfil = @'
Perfilar (PGO) es enseñarle a VODKA qué partes del juego usas de verdad, para que al compilarlo las optimice mejor. No cambia los gráficos: el juego va algo más suelto, sobre todo en la ciudad.

1. Pulsa "Perfilar otra vez". Se abre una ventana que compila un VODKA perfilador (unos 10 minutos).
2. Cuando ponga LISTO, ve a Jugar y juega 15-20 minutos como siempre: ciudad, a pie y en coche. Irá algo más lento; es normal.
3. Cierra el juego desde su ventana (la X o Alt+F4), no desde el Administrador de tareas.
4. El lanzador te ofrece terminar: otra ventana compila unos 10 minutos y deja puesto el VODKA optimizado.

Si algo sale mal, en Herramientas > Versión puedes volver a "Sin perfilar".
'@

# Modos: fps reales (con Frame Generation salen el doble en pantalla). Medido el 20 y 21/12: 30 clavados.
$modos = @(
    [pscustomobject]@{ Id = 'sin-stream'; Fps = 30; Titulo = 'Jugar';              Nota = 'Lo más fluido sin directo'
        Consejo = 'Con VODKA el juego aguanta 30 fps clavados (medido el 20 y 21/12).' },
    [pscustomobject]@{ Id = 'stream';     Fps = 27; Titulo = 'Transmitir';         Nota = 'Deja margen para Discord'
        Consejo = 'En Discord transmite a 720p y 30 fps: así le quitas menos gráfica al juego.' },
    [pscustomobject]@{ Id = 'estable';    Fps = 25; Titulo = 'Máxima estabilidad'; Nota = 'Lo más regular en todas partes'
        Consejo = 'El modo más regular de todos. Va bien también transmitiendo.' },
    [pscustomobject]@{ Id = 'maximo';     Fps = 33; Titulo = 'Máximos fps';        Nota = 'Sin probar todavía'
        Consejo = 'Por encima de 30 aún no está medido: si el resumen dice que no aguanta, vuelve a Jugar.' }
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


# ---------------------------------------------------------------- version para el PC del amigo (Ryzen 7 2700X + RTX 3060)
$equipo = 'amigo'
# De quien es este WISKY: el nombre sale en la ventana y los accesos; el corto, en Discord y en el archivo del perfil.
$amigo = 'Fernando'
$amigoCorto = 'Fer'
# Mensaje fijo del canal donde se deja el perfil: GitHub lo mira, compila la version y la publica. Sin el enlace del
# webhook (que solo esta en informes.ini) este numero no sirve de nada.
$buzon = '1585102264350023863'
$nombreApp = "WISKY $amigo"
$nombrePc = 'Ryzen 7 2700X'
$textoMemoria = 'Lo que VODKA reserva en la gráfica para texturas. Con 12 GB, Auto va bien.'
$modos = @(
    [pscustomobject]@{ Id = 'sin-stream'; Fps = 25; Titulo = 'Jugar';              Nota = 'Lo más fluido sin directo'
        Consejo = 'Si una partida no aguanta los fps, el lanzador los baja solo para la siguiente.' },
    [pscustomobject]@{ Id = 'stream';     Fps = 22; Titulo = 'Transmitir';         Nota = 'Deja margen para Discord'
        Consejo = 'En Discord transmite a 720p y 30 fps: así le quitas menos al juego.' },
    [pscustomobject]@{ Id = 'estable';    Fps = 20; Titulo = 'Máxima estabilidad'; Nota = 'Lo más regular en todas partes'
        Consejo = 'El modo más regular de todos. Va bien también transmitiendo.' },
    [pscustomobject]@{ Id = 'maximo';     Fps = 28; Titulo = 'Máximos fps';        Nota = 'Puede dar tirones'
        Consejo = 'Más fps solo en zonas tranquilas: en la ciudad el procesador no llega.' }
)
foreach ($a in $ajustes) {
    if ($a.Clave -eq 'frame_generator') { $a.Desc = 'En tu RTX 3060 solo funciona FSR (la de DLSS es para las RTX 40).'; $a.Op = @(@('fsr', 'FSR')) }
    if ($a.Clave -eq 'texture_detail') { $a.Desc = 'Bajarlo libera memoria de la gráfica (tienes 12 GB: no hace falta).' }
}
$versiones = @(
    [pscustomobject]@{ Archivo = 'vodka.exe.pgo';     Titulo = 'Optimizada';    Nota = 'Compilada para tu Ryzen 7 2700X y perfilada (PGO).' },
    [pscustomobject]@{ Archivo = 'vodka.exe.oficial'; Titulo = 'Oficial 0.9.0'; Nota = 'La de la web de VODKA, para cualquier PC. Por si la otra falla.' }
)
$guiaPerfil = @'
Perfilar (PGO) es enseñarle a VODKA qué partes del juego usas de verdad en TU PC, para que tu colega te compile un WISKY optimizado con tu partida. No cambia los gráficos: el juego va algo más suelto.

1. Pulsa "Empezar el perfilado". WISKY cambia solo a una versión perfiladora.
2. Ve a Jugar y juega 15-20 minutos como siempre: ciudad, a pie y en coche. Irá algo más lento; es normal.
3. Cierra el juego desde su ventana (la X o Alt+F4). No lo cierres desde el Administrador de tareas: se perdería el perfil.
4. El lanzador deja en tu escritorio un archivo PERFIL-WISKY-(fecha).zip y vuelve solo a la versión normal.
5. Si tienes conectado el Discord de tu colega, se le manda solo; si no, mándaselo tú. Te llegará una actualización de WISKY: el lanzador te avisa al abrirse y la pones con un botón (Herramientas → Actualizar). Tus partidas no se tocan.
'@

# ------------------------------------------------------------------------------------------------ estilos comunes
$estilos = @'
<ResourceDictionary xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
                    xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml">
  <LinearGradientBrush x:Key="Acento" StartPoint="0,0" EndPoint="1,1">
    <GradientStop Color="#F59E0B" Offset="0"/>
    <GradientStop Color="#FB923C" Offset="1"/>
  </LinearGradientBrush>
  <SolidColorBrush x:Key="Texto" Color="#F1F2F6"/>
  <SolidColorBrush x:Key="Gris" Color="#9A9DAD"/>
  <SolidColorBrush x:Key="FondoTarjeta" Color="#1C1E28"/>
  <SolidColorBrush x:Key="Borde" Color="#2C2F3D"/>

  <Style x:Key="Tarjeta" TargetType="RadioButton">
    <Setter Property="Foreground" Value="{StaticResource Texto}"/>
    <Setter Property="Cursor" Value="Hand"/>
    <Setter Property="Template">
      <Setter.Value>
        <ControlTemplate TargetType="RadioButton">
          <Border x:Name="b" CornerRadius="14" Background="{StaticResource FondoTarjeta}" BorderBrush="{StaticResource Borde}"
                  BorderThickness="1.5" Padding="14,12" Margin="5">
            <ContentPresenter/>
          </Border>
          <ControlTemplate.Triggers>
            <Trigger Property="IsMouseOver" Value="True">
              <Setter TargetName="b" Property="Background" Value="#232636"/>
            </Trigger>
            <Trigger Property="IsChecked" Value="True">
              <Setter TargetName="b" Property="BorderBrush" Value="{StaticResource Acento}"/>
              <Setter TargetName="b" Property="Background" Value="#3B2A17"/>
            </Trigger>
          </ControlTemplate.Triggers>
        </ControlTemplate>
      </Setter.Value>
    </Setter>
  </Style>

  <Style x:Key="Interruptor" TargetType="CheckBox">
    <Setter Property="Foreground" Value="{StaticResource Texto}"/>
    <Setter Property="Cursor" Value="Hand"/>
    <Setter Property="Margin" Value="0,5"/>
    <Setter Property="Template">
      <Setter.Value>
        <ControlTemplate TargetType="CheckBox">
          <Grid Background="Transparent">
            <Grid.ColumnDefinitions>
              <ColumnDefinition Width="*"/>
              <ColumnDefinition Width="Auto"/>
            </Grid.ColumnDefinitions>
            <ContentPresenter VerticalAlignment="Center" Margin="0,0,12,0"/>
            <Border x:Name="pista" Grid.Column="1" Width="42" Height="24" CornerRadius="12" Background="#343747">
              <Ellipse x:Name="bola" Width="18" Height="18" Margin="3,0" Fill="#C9CBD6" HorizontalAlignment="Left"/>
            </Border>
          </Grid>
          <ControlTemplate.Triggers>
            <Trigger Property="IsChecked" Value="True">
              <Setter TargetName="pista" Property="Background" Value="{StaticResource Acento}"/>
              <Setter TargetName="bola" Property="HorizontalAlignment" Value="Right"/>
              <Setter TargetName="bola" Property="Fill" Value="White"/>
            </Trigger>
          </ControlTemplate.Triggers>
        </ControlTemplate>
      </Setter.Value>
    </Setter>
  </Style>

  <Style x:Key="Principal" TargetType="Button">
    <Setter Property="Foreground" Value="White"/>
    <Setter Property="Cursor" Value="Hand"/>
    <Setter Property="FontSize" Value="18"/>
    <Setter Property="FontWeight" Value="SemiBold"/>
    <Setter Property="Template">
      <Setter.Value>
        <ControlTemplate TargetType="Button">
          <Border x:Name="b" CornerRadius="16" Background="{StaticResource Acento}" Height="58">
            <Border.Effect>
              <DropShadowEffect Color="#F59E0B" BlurRadius="22" ShadowDepth="0" Opacity="0.55"/>
            </Border.Effect>
            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
          </Border>
          <ControlTemplate.Triggers>
            <Trigger Property="IsMouseOver" Value="True">
              <Setter TargetName="b" Property="Opacity" Value="0.92"/>
            </Trigger>
            <Trigger Property="IsPressed" Value="True">
              <Setter TargetName="b" Property="Opacity" Value="0.8"/>
            </Trigger>
            <Trigger Property="IsEnabled" Value="False">
              <Setter TargetName="b" Property="Background" Value="#2B2E3C"/>
              <Setter TargetName="b" Property="Effect" Value="{x:Null}"/>
              <Setter Property="Foreground" Value="#9A9DAD"/>
            </Trigger>
          </ControlTemplate.Triggers>
        </ControlTemplate>
      </Setter.Value>
    </Setter>
  </Style>

  <Style x:Key="Secundario" TargetType="Button">
    <Setter Property="Foreground" Value="{StaticResource Texto}"/>
    <Setter Property="Cursor" Value="Hand"/>
    <Setter Property="FontSize" Value="12"/>
    <Setter Property="Template">
      <Setter.Value>
        <ControlTemplate TargetType="Button">
          <Border x:Name="b" CornerRadius="12" Background="{StaticResource FondoTarjeta}" BorderBrush="{StaticResource Borde}"
                  BorderThickness="1" Padding="10,9" Margin="4">
            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
          </Border>
          <ControlTemplate.Triggers>
            <Trigger Property="IsMouseOver" Value="True">
              <Setter TargetName="b" Property="Background" Value="#262938"/>
              <Setter TargetName="b" Property="BorderBrush" Value="#454A60"/>
            </Trigger>
          </ControlTemplate.Triggers>
        </ControlTemplate>
      </Setter.Value>
    </Setter>
  </Style>

  <Style x:Key="Icono" TargetType="Button">
    <Setter Property="Foreground" Value="{StaticResource Gris}"/>
    <Setter Property="Cursor" Value="Hand"/>
    <Setter Property="FontFamily" Value="Segoe Fluent Icons, Segoe MDL2 Assets"/>
    <Setter Property="FontSize" Value="11"/>
    <Setter Property="Template">
      <Setter.Value>
        <ControlTemplate TargetType="Button">
          <Border x:Name="b" CornerRadius="8" Background="Transparent" Width="34" Height="30">
            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
          </Border>
          <ControlTemplate.Triggers>
            <Trigger Property="IsMouseOver" Value="True">
              <Setter TargetName="b" Property="Background" Value="#2A2D3B"/>
              <Setter Property="Foreground" Value="White"/>
            </Trigger>
          </ControlTemplate.Triggers>
        </ControlTemplate>
      </Setter.Value>
    </Setter>
  </Style>

  <Style x:Key="Paso" TargetType="Button" BasedOn="{StaticResource Icono}">
    <Setter Property="FontSize" Value="12"/>
    <Setter Property="Foreground" Value="{StaticResource Texto}"/>
  </Style>

  <Style x:Key="Lista" TargetType="ListBox">
    <Setter Property="Background" Value="{StaticResource FondoTarjeta}"/>
    <Setter Property="Foreground" Value="{StaticResource Texto}"/>
    <Setter Property="BorderBrush" Value="{StaticResource Borde}"/>
    <Setter Property="BorderThickness" Value="1"/>
    <Setter Property="Padding" Value="4"/>
  </Style>
  <Style x:Key="Chip" TargetType="RadioButton">
    <Setter Property="Foreground" Value="#C9CBD6"/>
    <Setter Property="Cursor" Value="Hand"/>
    <Setter Property="FontSize" Value="12"/>
    <Setter Property="Template">
      <Setter.Value>
        <ControlTemplate TargetType="RadioButton">
          <Border x:Name="b" CornerRadius="9" Background="#22242F" BorderBrush="#2E3140" BorderThickness="1" Padding="11,5" Margin="3">
            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
          </Border>
          <ControlTemplate.Triggers>
            <Trigger Property="IsMouseOver" Value="True">
              <Setter TargetName="b" Property="Background" Value="#2A2D3D"/>
            </Trigger>
            <Trigger Property="IsChecked" Value="True">
              <Setter TargetName="b" Property="Background" Value="{StaticResource Acento}"/>
              <Setter TargetName="b" Property="BorderBrush" Value="Transparent"/>
              <Setter Property="Foreground" Value="White"/>
            </Trigger>
          </ControlTemplate.Triggers>
        </ControlTemplate>
      </Setter.Value>
    </Setter>
  </Style>

  <Style x:Key="Nav" TargetType="RadioButton">
    <Setter Property="Foreground" Value="#9A9DAD"/>
    <Setter Property="Cursor" Value="Hand"/>
    <Setter Property="FontSize" Value="13"/>
    <Setter Property="Template">
      <Setter.Value>
        <ControlTemplate TargetType="RadioButton">
          <Grid Margin="0,2">
            <Border x:Name="b" CornerRadius="12" Background="Transparent" Padding="12,10">
              <ContentPresenter VerticalAlignment="Center"/>
            </Border>
            <Border x:Name="marca" Width="4" CornerRadius="2" Margin="0,10" HorizontalAlignment="Left" Background="{StaticResource Acento}" Opacity="0"/>
          </Grid>
          <ControlTemplate.Triggers>
            <Trigger Property="IsMouseOver" Value="True">
              <Setter TargetName="b" Property="Background" Value="#1D1F2A"/>
              <Setter Property="Foreground" Value="#E4E6EE"/>
            </Trigger>
            <Trigger Property="IsChecked" Value="True">
              <Setter TargetName="b" Property="Background" Value="#22243A"/>
              <Setter TargetName="marca" Property="Opacity" Value="1"/>
              <Setter Property="Foreground" Value="White"/>
            </Trigger>
          </ControlTemplate.Triggers>
        </ControlTemplate>
      </Setter.Value>
    </Setter>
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
                  <ControlTemplate TargetType="Thumb">
                    <Border CornerRadius="4" Background="#3A3D4E" Margin="1,0"/>
                  </ControlTemplate>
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

# Ventana con el marco comun (esquinas redondas, sombra, barra propia). $cuerpo es el XAML de dentro.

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
            <GradientStop Color="#55F59E0B" Offset="0"/>
            <GradientStop Color="#00F59E0B" Offset="1"/>
          </RadialGradientBrush>
        </Ellipse.Fill>
      </Ellipse>
      <Ellipse Width="280" Height="280" HorizontalAlignment="Left" VerticalAlignment="Bottom" Margin="-140,0,0,-150" IsHitTestVisible="False">
        <Ellipse.Fill>
          <RadialGradientBrush>
            <GradientStop Color="#33FB923C" Offset="0"/>
            <GradientStop Color="#00FB923C" Offset="1"/>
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
    $color = switch ($tipo) { 'Error' { '#F87171' } 'Aviso' { '#FBBF24' } default { '#FB923C' } }
    $botones = if ($SiNo) {
        '<Button x:Name="bNo" Style="{StaticResource Secundario}" Content="Cancelar" Width="120"/>' +
        '<Button x:Name="bSi" Style="{StaticResource Secundario}" Content="Sí" Width="120" Foreground="#FB923C"/>'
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
    <Button x:Name="bSi" Style="{StaticResource Secundario}" Content="Restaurar esta" Width="140" Foreground="#FB923C"/>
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
        Poner-Estado 'Listo' '#34D399' "Perfilado cancelado: $nombreApp vuelve a ir normal."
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
    if (-not $SinPreguntar -and -not (Aviso "$guiaPerfil`n`n¿Empezamos?" 'Info' -SiNo)) { return }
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
    Poner-Estado 'Listo' '#34D399' 'Perfil guardado en el escritorio.'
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
        "Son 15-20 minutos jugando como siempre (irá algo más lento). Cierra el juego desde su ventana: el archivo PERFIL-WISKY sale en tu escritorio y, si tienes conectado el Discord de tu colega, se le manda solo.`n`n" +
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
    $txt = if ($perfil) { "Compilo el VODKA de tu amigo con SU perfil ($(Split-Path -Leaf $perfil)).`n`n" } else { "Rehago el VODKA de tu amigo con el último perfil que haya (el suyo si ya te lo mandó; si no, el tuyo).`n`n" }
    $txt += 'Se abre una ventana: tarda unos 10-25 minutos, deja Instalar WISKY.exe en tu escritorio y lo publica en GitHub para que a tu amigo le salga la actualización. Mejor no jugar mientras. ¿Empiezo?'
    if (-not $SinPreguntar -and -not (Aviso $txt 'Info' -SiNo)) { return }
    if ($perfil) { Start-Process -FilePath $cmd -ArgumentList "`"$perfil`"" -WorkingDirectory (Split-Path $cmd) }
    else { Start-Process -FilePath $cmd -WorkingDirectory (Split-Path $cmd) }
    $script:c.herrEstado.Text = 'Compilando el WISKY de tu amigo en otra ventana. Al acabar se publica como actualización.'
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
            Poner-Estado 'Listo' '#34D399' 'La actualización no se hizo; sigues con la de antes.'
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
    Poner-Estado 'Enviando' '#FBBF24' 'Mandando tu perfil a tu colega...'
    $texto = "🎯 **$amigoCorto** ha terminado la partida de perfilado (VODKA $versionVodka).`nDescarga este archivo con tu WISKY abierto y te preguntará si lo compila."
    En-Fondo $mandarPerfil @($i.url, $zip, $texto, "$amigoCorto (WISKY)", $buzon) {
        param($codigo, $err)
        $script:enviandoPerfil = $false
        if ($codigo -ge 200 -and $codigo -lt 300) {
            Remove-Item -LiteralPath $perfilPendiente -Force -ErrorAction SilentlyContinue
            Set-Content -LiteralPath $perfilEnviado -Value $script:perfilZip -Encoding UTF8
            Poner-Estado 'Listo' '#34D399' 'Perfil enviado a tu colega.'
            $null = Aviso "¡Perfil enviado! No tienes que hacer nada más.`n`nEn unas horas tendrás tu versión optimizada: el lanzador te avisará al abrirse."
        } else {
            Poner-Estado 'Listo' '#34D399' 'No se pudo mandar el perfil.'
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
    return "<Button x:Name=`"$nombre`" Style=`"{StaticResource Secundario}`" ToolTip=`"$(Texto-Xml $tip)`"><StackPanel Orientation=`"Horizontal`"><TextBlock Text=`"$glifo`" $ico FontSize=`"14`" Foreground=`"#FB923C`" VerticalAlignment=`"Center`" Margin=`"0,0,8,0`"/><TextBlock Text=`"$(Texto-Xml $texto)`" VerticalAlignment=`"Center`"/></StackPanel></Button>"
}

# --- Pagina Jugar
$tarjetas = ''
for ($i = 0; $i -lt $modos.Count; $i++) {
    $m = $modos[$i]
    $tarjetas += @"
<RadioButton x:Name="modo$i" Style="{StaticResource Tarjeta}" GroupName="modo" Tag="$i">
  <StackPanel>
    <TextBlock Text="$(Texto-Xml $m.Titulo)" FontSize="15" FontWeight="SemiBold"/>
    <TextBlock x:Name="det$i" FontSize="12" Foreground="#FB923C" Margin="0,3,0,2"/>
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
  <TextBlock x:Name="graficosEstado" FontSize="11" Foreground="#FB923C" Margin="4,0,0,8"/>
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
    <TextBlock x:Name="estadoP" Foreground="#FB923C" FontSize="12" TextWrapping="Wrap" Margin="2,8,0,0"/>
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
      <TextBlock Text="Cuando te mande su PERFIL-WISKY (un .zip), úsalo aquí: te compilo su WISKY optimizado con su partida y le llega solo como actualización." TextWrapping="Wrap" Margin="0,0,0,10"/>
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
      <TextBlock x:Name="actTexto" Text="Tienes VODKA 0.9.0. Mira si ha salido una versión nueva." TextWrapping="Wrap" VerticalAlignment="Center"/>
      $((Boton 'bAct' '&#xE895;' 'Buscar') -replace 'Style=', 'Grid.Column="1" Style=')
    </Grid>
  </Border>
  <TextBlock x:Name="herrEstado" FontSize="11" Foreground="#FB923C" TextWrapping="Wrap" Margin="4,0,0,8"/>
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
  <TextBlock x:Name="modsEstado" FontSize="11" Foreground="#FB923C" TextWrapping="Wrap" Margin="4,0,0,8"/>
</StackPanel>
</ScrollViewer>
"@

$cuerpo = @"
<Grid>
  <Grid.ColumnDefinitions><ColumnDefinition Width="220"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
  <Border x:Name="lateral" Background="#12131B" CornerRadius="20,0,0,20" Margin="0,-40,0,0"/>
  <DockPanel Margin="18,-26,14,18">
    <StackPanel DockPanel.Dock="Top" Margin="6,0,0,20" IsHitTestVisible="False">
      <TextBlock Text="WISKY" FontSize="34" FontWeight="Black" FontFamily="Segoe UI Variable Display, Segoe UI" Foreground="{StaticResource Acento}"/>
      <TextBlock Text="$amigo" FontSize="20" FontWeight="SemiBold" FontFamily="Segoe UI Variable Display, Segoe UI" Foreground="#F3F4F8" Margin="1,-6,0,4"/>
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
    <Border Grid.Column="5" CornerRadius="8" Background="#3B2A17" Padding="6,2" VerticalAlignment="Center" HorizontalAlignment="Right">
      <TextBlock Text="$gen" FontSize="11" Foreground="#FDBA74"/>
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

    try { $c.version.Text = "VODKA $versionVodka · {0}" -f $(if (Test-Path (Join-Path $binDir 'vodka.exe.pgo')) { "optimizada para $nombrePc" } else { 'oficial' }) } catch { $c.version.Text = "VODKA $versionVodka" }
    if ($equipo -eq 'amigo') {
        $vl = Version-Local
        $c.version.Text = "WISKY $(if ($vl) { $vl } else { '(sin versión)' }) · VODKA $versionVodka para $nombrePc"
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
                if ($equipo -eq 'amigo') {
                    # Antes del mensaje, para que llegue aunque lo deje abierto.
                    try { if ((Leer-Informes).activo -ne '0') { Enviar-Informe (Cabecera-Fin $codigo $significado) $resumen } } catch {}
                }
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
