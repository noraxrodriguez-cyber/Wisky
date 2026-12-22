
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
    param($url, $texto, $archivos, $pc)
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
            try { $i = [IO.File]::Open($f, 'Open', 'Read', 'ReadWrite'); try { $i.CopyTo($o) } finally { $i.Dispose() } } finally { $o.Dispose() }
        }
        $e = $z.CreateEntry('resumen.txt'); $w = New-Object IO.StreamWriter($e.Open(), [Text.Encoding]::UTF8)
        try { $w.Write("$texto`r`n`r`nPC: $pc") } finally { $w.Dispose() }
    } finally { $z.Dispose() }
    $contenido = "$texto`nPC: $pc"
    if ($contenido.Length -gt 1900) { $contenido = $contenido.Substring(0, 1900) + '…' }
    $cliente = New-Object System.Net.Http.HttpClient
    $cliente.Timeout = [TimeSpan]::FromSeconds(90)
    $m = New-Object System.Net.Http.MultipartFormDataContent
    $json = @{ username = 'WISKY'; content = $contenido } | ConvertTo-Json -Compress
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

function Enviar-Informe([string]$cabecera, [string]$resumen) {
    $i = Leer-Informes
    if (-not (Webhook-Valido $i.url)) { return }
    $ver = try { Version-Local } catch { '' }
    $perfilando = Test-Path $marcaPerfil
    $exe = try { $v = Version-Actual; if ($v) { $v.Titulo } else { 'otra' } } catch { '?' }
    $texto = "**WISKY $ver** · $('{0:dd/MM HH:mm}' -f (Get-Date))`n$cabecera`nVersión: $exe$(if ($perfilando) { ' · PERFILANDO' })`n```````n$resumen`n``````"
    $archivos = @($logPath, (Join-Path $aqui 'data\7952987A\crashes.log'), $cfgPath, $optionsPath)
    $script:c.infTexto.Text = 'Enviando el informe...'
    En-Fondo $enviarInforme @($i.url, $texto, $archivos, '') {
        param($codigo, $err)
        if ($codigo -ge 200 -and $codigo -lt 300) { $script:c.infTexto.Text = "Informe enviado a tu colega ($('{0:HH:mm}' -f (Get-Date)))." }
        else { $script:c.infTexto.Text = "No se pudo mandar el informe ($(if ($err) { $err } else { "código $codigo" }))." }
    }
}
