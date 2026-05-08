@echo off
REM Tunel publico para o backend Nest (porta 3000).
REM Corre NUMA janela - usa o URL HTTPS que aparecer em NEXT_PUBLIC_API_URL e API_BASE_URL nos APKs.
cd /d "%~dp0"

where ngrok >nul 2>&1
if errorlevel 1 (
  echo [ERRO] ngrok nao encontrado no PATH.
  pause
  exit /b 1
)

echo === ox-api - localhost:3000 ===
echo Arranca o ox-backend antes disto.
echo Fecha com Ctrl+C quando nao precisares.
echo.

ngrok http 3000
