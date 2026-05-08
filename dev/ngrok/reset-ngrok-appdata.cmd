@echo off
REM Opcao A: backup + remove ngrok.yml em AppData (corrige YAML/authtoken invalido).
REM Depois corre manualmente: ngrok config add-authtoken TEU_TOKEN
REM Uso: reset-ngrok-appdata.cmd        (pausa no fim)
REM      reset-ngrok-appdata.cmd /q     (sem pausa)
setlocal
set "CFG=%LOCALAPPDATA%\ngrok\ngrok.yml"

if /i "%~1"=="/q" set "QUIET=1"

if not exist "%CFG%" (
  echo Nao existe %CFG%
  echo Se o ngrok ainda der erro, corre: ngrok config add-authtoken TEU_TOKEN
  if not defined QUIET pause
  exit /b 0
)

copy /y "%CFG%" "%CFG%.bak" >nul
echo Backup: %CFG%.bak
del "%CFG%"
echo Removido: %CFG%
echo.
echo Proximo passo ^(cola o token do dashboard ngrok^):
echo   ngrok config add-authtoken TEU_TOKEN_AQUI
echo.
if not defined QUIET pause
