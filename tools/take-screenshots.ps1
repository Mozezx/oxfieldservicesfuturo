# take-screenshots.ps1
# Automacao de screenshots do OX Field Services App via adb
# Uso: .\take-screenshots.ps1
# Pre-requisito: app rodando no dispositivo Android (flutter run)

$adb = "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe"
$outBase = "$PSScriptRoot\..\docs\screenshots"
$device = "RZGYB0FL0CL"

function Shot {
    param([string]$folder, [string]$name)
    $path = "$outBase\$folder\$name.png"
    & $adb -s $device exec-out screencap -p | Set-Content -Path $path -Encoding Byte
    Write-Host "  -> $folder/$name.png"
    Start-Sleep -Milliseconds 600
}

function DumpUI {
    & $adb -s $device shell uiautomator dump /sdcard/ui.xml | Out-Null
    $tmpXml = "$env:TEMP\ox_ui.xml"
    & $adb -s $device pull /sdcard/ui.xml $tmpXml | Out-Null
    return [xml](Get-Content $tmpXml -Encoding UTF8)
}

function FindNode {
    param([xml]$xml, [string]$text)
    $nodes = $xml.hierarchy.node | Where-Object { $_ -ne $null }
    function SearchNode($node) {
        if ($node.text -eq $text -or $node."content-desc" -eq $text) { return $node }
        foreach ($child in $node.node) {
            $found = SearchNode $child
            if ($found) { return $found }
        }
        return $null
    }
    foreach ($root in $nodes) {
        $found = SearchNode $root
        if ($found) { return $found }
    }
    return $null
}

function TapText {
    param([string]$text, [int]$waitMs = 1500)
    $xml = DumpUI
    $node = FindNode $xml $text
    if (-not $node) {
        Write-Warning "Elemento '$text' nao encontrado na UI"
        return $false
    }
    $bounds = $node.bounds  # formato: [l,t][r,b]
    if ($bounds -match '\[(\d+),(\d+)\]\[(\d+),(\d+)\]') {
        $cx = [int](([int]$Matches[1] + [int]$Matches[3]) / 2)
        $cy = [int](([int]$Matches[2] + [int]$Matches[4]) / 2)
        & $adb -s $device shell input tap $cx $cy
        Start-Sleep -Milliseconds $waitMs
        return $true
    }
    return $false
}

function TypeText {
    param([string]$text, [int]$waitMs = 500)
    # Limpa campo atual e digita
    & $adb -s $device shell input keyevent KEYCODE_CTRL_A
    $escaped = $text -replace ' ', '%s'
    & $adb -s $device shell input text $escaped
    Start-Sleep -Milliseconds $waitMs
}

function TapCoord {
    param([int]$x, [int]$y, [int]$waitMs = 1200)
    & $adb -s $device shell input tap $x $y
    Start-Sleep -Milliseconds $waitMs
}

function Wait {
    param([int]$ms = 2000)
    Start-Sleep -Milliseconds $ms
}

function PressBack {
    & $adb -s $device shell input keyevent KEYCODE_BACK
    Start-Sleep -Milliseconds 1000
}

# ============================================================
# FASE 1 — Telas Publicas
# ============================================================
Write-Host "`n=== FASE 1: Telas Publicas ===" -ForegroundColor Cyan

Write-Host "1.1 Splash..."
Wait 3000
Shot "fase-1-publicas" "01_splash"

Write-Host "1.2 Onboarding..."
Wait 2000
Shot "fase-1-publicas" "02_onboarding"

Write-Host "1.3 Login vazio..."
TapText "Entrar" 500
Wait 1500
Shot "fase-1-publicas" "03_login_empty"

Write-Host "1.4 Forgot Password..."
TapText "Esqueceu a senha" 1500
Shot "fase-1-publicas" "06_forgot_password"
PressBack
Wait 1000

Write-Host "1.5 Register vazio..."
TapText "Criar conta" 1500
Shot "fase-1-publicas" "05_register_empty"
PressBack
Wait 1000

# ============================================================
# FASE 2 — Login com mari@gmail.com
# ============================================================
Write-Host "`n=== FASE 2: Login com dados reais ===" -ForegroundColor Cyan

# Preenche email
Write-Host "2.1 Preenchendo email..."
TapText "Email" 800
TypeText "mari@gmail.com"

# Preenche senha
TapText "Senha" 800
TypeText "password"
Shot "fase-1-publicas" "04_login_filled"

Write-Host "2.2 Fazendo login..."
TapText "Entrar" 4000
Shot "fase-2-dados-reais" "08_projects_list"

Write-Host "2.3 Notificacoes..."
TapText "Notificacoes" 2000
Shot "fase-2-dados-reais" "09_notifications"

Write-Host "2.4 Perfil..."
TapText "Perfil" 2000
Shot "fase-2-dados-reais" "10_profile"

# Volta para lista de projetos
TapText "Projetos" 2000

Write-Host "2.5 Detalhe de projeto..."
# Toca no primeiro projeto da lista
$xml = DumpUI
# Procura o primeiro item com texto que parece nome de projeto (heuristica)
Wait 1000
TapCoord 540 600 3000
Shot "fase-2-dados-reais" "11_project_detail_top"

Write-Host "2.6 Scroll no detalhe do projeto..."
& $adb -s $device shell input swipe 540 1200 540 400 800
Wait 1000
Shot "fase-2-dados-reais" "12_project_detail_phases"

& $adb -s $device shell input swipe 540 1200 540 400 800
Wait 1000
Shot "fase-2-dados-reais" "13_project_detail_gallery"

Write-Host "2.7 Fase do projeto..."
# Toca na primeira fase disponivel
TapCoord 540 700 3000
Shot "fase-2-dados-reais" "14_phase_detail"

Write-Host "2.8 Comentarios de evidencia..."
# Toca na primeira evidencia
TapCoord 540 600 3000
Shot "fase-2-dados-reais" "15_evidence_comments"
PressBack; Wait 500
PressBack; Wait 500

# Volta para lista de projetos
PressBack; Wait 500

# ============================================================
# FASE 3 — Logout
# ============================================================
Write-Host "`n=== FASE 3: Logout ===" -ForegroundColor Cyan

TapText "Perfil" 1500
& $adb -s $device shell input swipe 540 1200 540 400 800
Wait 1000
Shot "fase-3-logout" "20_logout_confirm"
TapText "Sair" 3000

# ============================================================
# FASE 4 — Nova conta (estado vazio)
# ============================================================
Write-Host "`n=== FASE 4: Nova conta / placeholders ===" -ForegroundColor Cyan

$newEmail = "ox_screenshot_test@yopmail.com"
$newPass  = "Test@12345"

Wait 1500
TapText "Criar conta" 2000
Shot "fase-4-estado-vazio" "21_register_empty"

TapText "Email" 800
TypeText $newEmail
TapText "Senha" 800
TypeText $newPass
Shot "fase-4-estado-vazio" "21_register_filled"

TapText "Criar conta" 5000

Write-Host "4.1 Lista de projetos vazia..."
Shot "fase-4-estado-vazio" "22_projects_list_empty"

Write-Host "4.2 Notificacoes vazias..."
TapText "Notificacoes" 2000
Shot "fase-4-estado-vazio" "23_notifications_empty"

Write-Host "4.3 Perfil novo usuario..."
TapText "Perfil" 2000
Shot "fase-4-estado-vazio" "24_profile_new_user"

Write-Host "`n=== Screenshots concluidas! ===" -ForegroundColor Green
Write-Host "Arquivos em: $outBase"