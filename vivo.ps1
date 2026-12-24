# Abre el lanzador de verdad, pulsa cosas y simula una partida.
param([string]$ps1,[string]$fotos)
$ErrorActionPreference='Stop'
Add-Type -AssemblyName UIAutomationClient,UIAutomationTypes,System.Windows.Forms,System.Drawing
$d='C:\c\vivo'; New-Item -ItemType Directory -Force "$d\bin",$fotos | Out-Null
Copy-Item $ps1 "$d\Lanzador Vodka.ps1"; Copy-Item lanzador\fuentes "$d\bin\fuentes" -Recurse; Copy-Item lanzador\wisky.ico "$d\bin"
Set-Content "$d\version.txt" 'v2099.1.1.1'
foreach($x in 'vodka.exe','vodka.exe.oficial'){ Set-Content "$d\bin\$x" 'x' }
& .\muestra.ps1 $d
Copy-Item muestra.ps1 $d
# launch falso: "juega" 70 s y deja un registro nuevo
Set-Content "$d\bin\launch.ps1" @'
param([switch]$SeriesS)
$a=Split-Path $PSScriptRoot; $e="$a\logs\play.log.err"; Set-Content $e '2026 INFO larp_gpu::host: 30.0 fps, 33.3 ms/frame, 1 draws/frame; x'; Start-Sleep 25; Add-Content $e '2026 INFO larp_gpu::host: 30.0 fps, 33.3 ms/frame, 6449 draws/frame; x'; Start-Sleep 45; Remove-Item $e
Copy-Item "$a\historial.csv" "$a\h.bak"; & "$a\muestra.ps1" $a; Copy-Item "$a\h.bak" "$a\historial.csv" -Force; exit 0
'@
# Discord de mentira: apunta lo que le mandan
$falso=Start-Job -ArgumentList "$fotos\discord.txt" { param($f)
 $op=[IO.Pipes.PipeOptions]::Asynchronous
 $s=New-Object IO.Pipes.NamedPipeServerStream('discord-ipc-phoenix',[IO.Pipes.PipeDirection]::InOut,4,[IO.Pipes.PipeTransmissionMode]::Byte,$op)
 while($true){ $s.WaitForConnection(); Add-Content $f "$(Get-Date -f HH:mm:ss) CONECTA" -Encoding UTF8
  try{ while($true){ $c=New-Object byte[] 8; if($s.Read($c,0,8) -lt 8){break}; $n=[BitConverter]::ToInt32($c,4); $b=New-Object byte[] $n; [void]$s.Read($b,0,$n); $j=[Text.Encoding]::UTF8.GetString($b)
   Add-Content $f "$(Get-Date -f HH:mm:ss) op$([BitConverter]::ToInt32($c,0)) $j" -Encoding UTF8
   $r=[Text.Encoding]::UTF8.GetBytes('{"cmd":"DISPATCH","evt":"READY","data":{}}'); $o=[byte[]]([BitConverter]::GetBytes(1)+[BitConverter]::GetBytes($r.Length)+$r); $s.Write($o,0,$o.Length); $s.Flush() } }catch{ Add-Content $f "$_" }
  Add-Content $f "$(Get-Date -f HH:mm:ss) SE VA"; $s.Disconnect() } }
Start-Sleep 3
$p=Start-Process powershell -PassThru -WindowStyle Hidden -RedirectStandardError "$fotos\err.txt" -ArgumentList '-NoProfile','-STA','-ExecutionPolicy','Bypass','-File',"`"$d\Lanzador Vodka.ps1`""
$A=[Windows.Automation.AutomationElement]; $raiz=$A::RootElement
function Ventanas { $raiz.FindAll('Children',(New-Object Windows.Automation.PropertyCondition($A::ProcessIdProperty,$p.Id))) }
function Busca($id){ foreach($w in Ventanas){ $e=$w.FindFirst('Descendants',(New-Object Windows.Automation.PropertyCondition($A::AutomationIdProperty,$id))); if($e){return $e} } }
function Foto($n){ $b=[Windows.Forms.Screen]::PrimaryScreen.Bounds; $i=New-Object Drawing.Bitmap $b.Width,$b.Height; $g=[Drawing.Graphics]::FromImage($i); $g.CopyFromScreen(0,0,0,0,$b.Size); $i.Save("$fotos\$n.png") }
function Marca($id){ (Busca $id).GetCurrentPattern([Windows.Automation.SelectionItemPattern]::Pattern).Select() }
function Pulsa($id){ (Busca $id).GetCurrentPattern([Windows.Automation.InvokePattern]::Pattern).Invoke() }
function Lee($id){ $e=Busca $id; if($e){$e.Current.Name}else{'(no esta)'} }
$t0=Get-Date; while(-not (Busca 'jugar') -and ((Get-Date)-$t0).TotalSeconds -lt 60){Start-Sleep -m 300}
"abre en $([int]((Get-Date)-$t0).TotalMilliseconds) ms"; Start-Sleep 5; Foto '1-abierto'
"horas: $(Lee horasNum) / $(Lee horasPie) / lineas historial $(@(Get-Content "$d\historial.csv").Count)"
foreach($n in 'navGraficos','navStats','navPartidas','navMods','navHerr'){ Marca $n; Start-Sleep -m 900; "$n -> $(Lee tituloPag) | $(Lee estado)" }
Foto '2-herr'; Marca 'navGraficos'; Start-Sleep 1; Marca 'aj1_2'; Start-Sleep -m 300; "ajuste: $(Lee estado)"
Marca 'navStats'; Start-Sleep 1; Pulsa 'bCompartir'; Start-Sleep 2; "copiar: $(Lee estado)"
"portapapeles con imagen: $([Windows.Forms.Clipboard]::ContainsImage())"
Marca 'navJugar'; Start-Sleep 1; Marca 'modo1'; Pulsa 'mas'; Start-Sleep -m 300; "fps $(Lee numFps)"
Pulsa 'jugar'; Start-Sleep 5; "titulo ventana jugando: $((Get-Process -Id $p.Id).MainWindowTitle)"
Start-Sleep 22; "tras entrar: $((Get-Process -Id $p.Id).MainWindowTitle)"; Start-Sleep 38; "al minuto: $((Get-Process -Id $p.Id).MainWindowTitle)"; Start-Sleep 22; Foto '3-fin'
$dlg=Ventanas; "ventanas: $($dlg.Count)"
foreach($w in Ventanas){ foreach($e in $w.FindAll('Descendants',(New-Object Windows.Automation.PropertyCondition($A::ControlTypeProperty,[Windows.Automation.ControlType]::Text)))){ if($e.Current.Name -match 'jugadas en total|Fps reales:'){ '---- aviso'; $e.Current.Name } } }
Pulsa 'bSi'; Start-Sleep 2
"horas: $(Lee horasNum) h $(Lee horasMin) / $(Lee horasPie) / lineas historial $(@(Get-Content "$d\historial.csv").Count) / jugar: $(Lee jugar) $(Lee jugarTexto) / $(Lee estado)"
Foto '4-despues'; $c0=(Get-Process -Id $p.Id).CPU; Start-Sleep 10; "CPU quieto: $([math]::Round(((Get-Process -Id $p.Id).CPU-$c0)*10,1)) % de un nucleo"
Pulsa 'bCerrarV'; Start-Sleep 3; "cerrado: $($p.HasExited)"; 'discord:'; Get-Content "$fotos\discord.txt" -Encoding UTF8; 'ini:'; Get-Content "$d\lanzador.ini"; 'stderr:'; Get-Content "$fotos\err.txt"
Stop-Job $falso; if(-not $p.HasExited){ $p.Kill(); exit 1 }
