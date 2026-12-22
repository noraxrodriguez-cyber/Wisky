# Lanzador de VODKA (version 3, Claude 21/12). Ventana con menu lateral:
#   Jugar        modo, fps, opciones rapidas y resumen de la ultima partida.
#   Graficos     ajustes del juego (data\7952987A\settings.ini) y memoria de texturas (options.ini).
#   Estadisticas tus ultimas partidas (logs\play.log y logs\anteriores) con sus fps, regularidad y tirones.
#   Partidas     guardados: verlos, copiarlos y volver a una copia.
#   Herramientas version de VODKA (optimizada, sin PGO, oficial), ajuste solo de fps, carpetas, actualizaciones.
# Las opciones de cada partida llegan al juego por user.ps1 (variables LANZADOR_*). Lo elegido se guarda en
# lanzador.ini. Se abre con VODKA.exe (anclable a la barra de tareas) o con "Lanzador Vodka.cmd".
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
$exeLanzador = Join-Path $aqui 'VODKA.exe'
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
    [pscustomobject]@{ Archivo = 'vodka.exe.sin-pgo'; Titulo = 'Sin perfilar';          Nota = 'Compilada para tu i7, sin PGO.' },
    [pscustomobject]@{ Archivo = 'vodka.exe.oficial'; Titulo = 'Oficial 0.8.1';         Nota = 'La de la web de VODKA, para cualquier PC.' }
)
