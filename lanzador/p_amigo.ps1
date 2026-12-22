
# ---------------------------------------------------------------- version para el PC del amigo (Ryzen 7 2700X + RTX 3060)
$equipo = 'amigo'
$nombreApp = 'WISKY'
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
    [pscustomobject]@{ Archivo = 'vodka.exe.oficial'; Titulo = 'Oficial 0.8.1'; Nota = 'La de la web de VODKA, para cualquier PC. Por si la otra falla.' }
)
$guiaPerfil = @'
Perfilar (PGO) es enseñarle a VODKA qué partes del juego usas de verdad en TU PC, para que tu colega te compile un WISKY optimizado con tu partida. No cambia los gráficos: el juego va algo más suelto.

1. Pulsa "Empezar el perfilado". WISKY cambia solo a una versión perfiladora.
2. Ve a Jugar y juega 15-20 minutos como siempre: ciudad, a pie y en coche. Irá algo más lento; es normal.
3. Cierra el juego desde su ventana (la X o Alt+F4). No lo cierres desde el Administrador de tareas: se perdería el perfil.
4. El lanzador deja en tu escritorio un archivo PERFIL-VODKA-(fecha).zip y vuelve solo a la versión normal.
5. Mándale ese archivo a tu colega. Te llegará una actualización de WISKY: el lanzador te avisa al abrirse y la pones con un botón (Herramientas → Actualizar). Tus partidas no se tocan.
'@
