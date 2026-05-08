@echo off
REM Abre DUAS janelas CMD: uma para API ^(3000^) e outra para admin ^(3001^).
REM Cada uma mostra o seu proprio URL ngrok ^(dois links diferentes^).
cd /d "%~dp0"

where ngrok >nul 2>&1
if errorlevel 1 (
  echo [ERRO] ngrok nao encontrado no PATH.
  pause
  exit /b 1
)

start "ngrok API :3000" cmd /k "%~dp0start-ngrok-api.cmd"
timeout /t 1 /nobreak >nul
start "ngrok Admin :3001" cmd /k "%~dp0start-ngrok-admin.cmd"

echo Abriram-se duas janelas. Copia o URL HTTPS de cada uma para o sitio certo:
echo   - janela API   -^> NEXT_PUBLIC_API_URL no admin e build-apks-ngrok.cmd
echo   - janela Admin -^> abrir no browser para o painel
exit /b 0
