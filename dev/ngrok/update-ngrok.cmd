@echo off
cd /d "%~dp0"
where ngrok >nul 2>&1
if errorlevel 1 (
  echo [ERRO] ngrok nao encontrado no PATH.
  pause
  exit /b 1
)
echo A atualizar o agente ngrok ^(ERR_NGROK_121 = versao antiga demais^)...
ngrok update --config "%~dp0ngrok-update-min.yml"
if errorlevel 1 (
  pause
  exit /b 1
)
echo.
ngrok version
pause
