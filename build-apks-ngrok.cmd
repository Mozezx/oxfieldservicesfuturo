@echo off
REM Gera APK release dos dois apps com backend ngrok + Supabase anon key embutidos.
REM main.dart usa String.fromEnvironment('SUPABASE_ANON_KEY') — sem isto fica YOUR_SUPABASE_ANON_KEY e login da "invalid api key".
REM O mesmo valor que NEXT_PUBLIC_SUPABASE_ANON_KEY no ox-admin (.env).
REM
REM Uso ^(na mesma janela CMD, antes do script^):
REM   set "SUPABASE_ANON_KEY=cole_a_chave_anon_aqui"
REM   build-apks-ngrok.cmd https://teu-subdominio.ngrok-free.dev

setlocal EnableDelayedExpansion
if "%~1"=="" (
  echo.
  echo Uso:
  echo   set "SUPABASE_ANON_KEY=sua_chave_anon_do_dashboard_supabase"
  echo   %~nx0 https://SEU_TUNEL_API.ngrok-free.dev
  echo.
  echo A chave anon esta em: Supabase Dashboard -^> Settings -^> API -^> anon public
  echo ^(igual ao NEXT_PUBLIC_SUPABASE_ANON_KEY do ox-admin^).
  echo.
  exit /b 1
)

if "!SUPABASE_ANON_KEY!"=="" (
  echo [ERRO] Variavel SUPABASE_ANON_KEY nao definida.
  echo   set "SUPABASE_ANON_KEY=eyJ..."
  echo   %~nx0 %~1
  echo.
  exit /b 1
)

set "API_BASE=%~1"
echo API_BASE_URL=!API_BASE!
echo SUPABASE_ANON_KEY=^(definida^)
echo.

pushd "%~dp0ox-app-client"
call flutter pub get
if errorlevel 1 goto :err
call flutter build apk --release --target-platform android-arm64 --no-tree-shake-icons --dart-define=API_BASE_URL=!API_BASE! --dart-define=SUPABASE_ANON_KEY=!SUPABASE_ANON_KEY!
if errorlevel 1 goto :err
echo.
echo [client] APK: %CD%\build\app\outputs\flutter-apk\app-release.apk
popd

pushd "%~dp0ox-app-worker"
call flutter pub get
if errorlevel 1 goto :err
call flutter build apk --release --target-platform android-arm64 --no-tree-shake-icons --dart-define=API_BASE_URL=!API_BASE! --dart-define=SUPABASE_ANON_KEY=!SUPABASE_ANON_KEY!
if errorlevel 1 goto :err
echo.
echo [worker] APK: %CD%\build\app\outputs\flutter-apk\app-release.apk
popd

echo.
echo Concluido. Envia os dois APK ao tester.
exit /b 0

:err
echo.
echo [ERRO] Build falhou.
exit /b 1
