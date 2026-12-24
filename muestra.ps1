# Datos inventados para ver la ventana llena (solo para las capturas).
param([string]$d)
$inv=[Globalization.CultureInfo]::InvariantCulture; $rnd=New-Object Random 5
New-Item -ItemType Directory -Force "$d\logs\anteriores","$d\bin\plugins","$d\bin\scripts\.disabled","$d\copias-partidas\auto-20261222-201500","$d\copias-partidas\manual-20261221-190000" | Out-Null
$f=@('"inicio","seg","media","cap","limite","p95","tirones","gordos","peor","generador","errores","log"'); $hoy=(Get-Date).Date
foreach($k in 200,199,198,197,196,195,194,193,192,191,190,189,188,187,186,185,184,183,182,181,180,179,178,177,176,175,174,173,172,171,170,169,168,167,166,165,164,163,162,161,160,159,158,157,156,155,27,26,24,23,22,20,19,17,16,15,13,12,11,9,8,6,4,3,2,1,1){ $s=$rnd.Next(900,7800); if($k -eq 170){$s=43140}; $m=24+$rnd.NextDouble()*1; $l=0.8+$rnd.NextDouble()*0.2
 $f+=('"{0}","{1}","{2}","25","{3}","{4}","{5}","1","340","FSR","0","x{6}"' -f $hoy.AddDays(-$k).AddHours($(if($k%7){18+$rnd.Next(0,5)}else{3})).ToString('yyyy-MM-dd HH:mm:ss',$inv),$s,$m.ToString('0.##',$inv),$l.ToString('0.###',$inv),(41+$rnd.NextDouble()*6).ToString('0.#',$inv),$rnd.Next(0,14),$k) }
[IO.File]::WriteAllLines("$d\historial.csv",$f)
$t=[DateTime]::UtcNow.AddMinutes(-47); $L=New-Object Collections.Generic.List[string]
$L.Add($t.ToString("yyyy-MM-dd'T'HH:mm:ss.000000",$inv)+'Z  INFO larp: frame_rate=25 (LARP_FRAME_RATE)')
$L.Add($t.ToString("yyyy-MM-dd'T'HH:mm:ss.000000",$inv)+'Z  INFO larp_gpu: FSR frame generation: on')
for($i=0;$i -lt 540;$i++){ $u=$t.AddSeconds(5*$i).ToString("yyyy-MM-dd'T'HH:mm:ss.000000",$inv)+'Z'
 $x=25-[Math]::Abs($rnd.NextDouble()-0.5)*0.4; if($i%67 -gt 58){$x=19+$rnd.NextDouble()*4}
 $L.Add("$u  INFO larp_gpu::host: $($x.ToString('0.0',$inv)) fps, 40.1 ms, 4200 draws/frame"); $L.Add("$u  INFO larp_gpu: times between presents over 125 frames: median 40.0 95th percentile $((42+$rnd.NextDouble()*4).ToString('0.0',$inv))")
 if($i%130 -eq 100){$L.Add("$u  WARN larp_gpu: hitch: frame interval exceeded threshold dt_ms=212.4")} }
[IO.File]::WriteAllLines("$d\logs\play.log",$L)
Set-Content "$d\bin\xinput1_4.dll" 'x'; Set-Content "$d\bin\vise-bundle.json" '{"version":"1.4.0"}'
[IO.File]::WriteAllBytes("$d\bin\plugins\mapa-ampliado.asi",(New-Object byte[] 1400000)); Set-Content "$d\bin\scripts\.disabled\hora-real.luau" 'x'
