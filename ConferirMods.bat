@echo off
title Conferidor de mods - All of Create Aeronautics
echo Buscando o conferidor...
powershell -NoProfile -ExecutionPolicy Bypass -Command "$log = Join-Path $env:TEMP 'conferidor-mods.log'; try { Start-Transcript -Path $log -Force | Out-Null } catch {}; try { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12; $w = New-Object Net.WebClient; $w.Encoding = [Text.Encoding]::UTF8; $s = $w.DownloadString('https://raw.githubusercontent.com/Dollyeee/create-aeronautics-mods/main/conferir.ps1?t=' + [DateTime]::UtcNow.Ticks); & ([scriptblock]::Create($s)) } catch { Write-Host ('Erro: ' + $_.Exception.Message) -ForegroundColor Red }; try { Stop-Transcript | Out-Null } catch {}; Write-Host ''; Write-Host ('Registro salvo em: ' + $log); Read-Host 'Aperte ENTER para fechar' | Out-Null"
if errorlevel 1 (
  echo.
  echo O PowerShell nao rodou. Tire um print desta tela e mande para quem te passou o arquivo.
  pause
)
