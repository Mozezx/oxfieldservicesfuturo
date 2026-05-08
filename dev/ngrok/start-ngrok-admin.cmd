@echo off
REM Tunel publico para o Next.js admin (porta 3001).
REM Corre nOUTRA janela - URL diferente do da API.
cd /d "%~dp0"

where ngrok >nul 2>&1
if errorlevel 1 (
  echo [ERRO] ngrok nao encontrado no PATH.
  pause
  exit /b 1
)

echo === ox-admin - localhost:3001 ===
echo Arranca ox-admin ^(npm run dev^) antes disto.
echo Fecha com Ctrl+C quando nao precisares.
echo.

ngrok http 3001
