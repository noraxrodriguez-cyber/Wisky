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
    if ($nombreApp -ne 'VODKA') {
        # Con el nombre nuevo, fuera los accesos viejos que llevan a este mismo lanzador.
        foreach ($v in @((Join-Path ([Environment]::GetFolderPath('Desktop')) 'VODKA.lnk'), (Join-Path ([Environment]::GetFolderPath('Programs')) 'VODKA.lnk'))) {
            try { if ((Test-Path $v) -and ($sh.CreateShortcut($v).WorkingDirectory -eq $aqui)) { Remove-Item $v -Force } } catch {}
        }
    }
}
