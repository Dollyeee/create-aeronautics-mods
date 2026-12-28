@echo off
title Conferidor de mods - All of Create Aeronautics
echo Buscando o conferidor...
powershell -NoProfile -ExecutionPolicy Bypass -Command "try { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12; $w = New-Object Net.WebClient; $w.Encoding = [Text.Encoding]::UTF8; $s = $w.DownloadString('https://raw.githubusercontent.com/Dollyeee/create-aeronautics-mods/main/conferir.ps1?t=' + [DateTime]::UtcNow.Ticks); & ([scriptblock]::Create($s)) } catch { Write-Host ('Erro: ' + $_.Exception.Message) -ForegroundColor Red }"
echo.
pause
