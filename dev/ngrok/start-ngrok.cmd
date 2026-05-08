@echo off
cd /d "%~dp0"

where ngrok >nul 2>&1
if errorlevel 1 (
  echo [ERRO] Comando "ngrok" nao encontrado no PATH.
  echo Instala com: winget install Ngrok.Ngrok
  echo Depois FECHA e ABRE de novo o terminal ^(ou reinicia o Cursor/VS Code^).
  pause
  exit /b 1
)

echo A arrancar tunel ox-api ^(3000^) e ox-admin ^(3001^)...
echo Confirma que ox-backend e ox-admin ^(npm run dev^) ja estao a correr.
echo.
echo NOTA: AppData\ngrok\ngrok.yml e v3 — `ngrok start` legacy nao o usa. Usa ngrok.local.yml ou NGROK_AUTHTOKEN.
echo Se der ERR_NGROK_121 ^(agente velho^): corre update-ngrok.cmd
echo.

set "LOCAL_AUTH=%~dp0ngrok.local.yml"
set "TUNNELS=%~dp0ngrok.yml"

if exist "%LOCAL_AUTH%" (
  echo Usando autenticacao: ngrok.local.yml + ngrok.yml
  ngrok start --all --config "%LOCAL_AUTH%" --config "%TUNNELS%"
  exit /b %ERRORLEVEL%
)

if defined NGROK_AUTHTOKEN (
  echo Usando NGROK_AUTHTOKEN + ngrok.yml
  ngrok start --all --config "%TUNNELS%" --authtoken "%NGROK_AUTHTOKEN%"
  exit /b %ERRORLEVEL%
)

echo [ERRO] Falta autenticacao compativel com `ngrok start`.
echo.
echo Opcao A: copy ngrok.local.yml.example ngrok.local.yml e cola o token do dashboard.
echo Opcao B: set NGROK_AUTHTOKEN=teu_token ^(nesta janela CMD^) e volta a correr este script.
echo.
pause
exit /b 1
