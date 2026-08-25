# CN RAIZ / M@NDR@CK — LAB/APPS PREFLIGHT (READ-ONLY)
# Escopo: inventário seguro do Windows para converter OBSERVED -> CONFIRMED.
# Não altera firewall, não desinstala apps, não encerra processos, não lê segredos.

$ErrorActionPreference = 'Continue'
$ProgressPreference = 'SilentlyContinue'

$timestamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$baseDir = Join-Path $env:USERPROFILE 'Documents\CN_RAIZ\LAB_PREFLIGHT'
New-Item -ItemType Directory -Force -Path $baseDir | Out-Null

$reportJson = Join-Path $baseDir "CN_LAB_PREFLIGHT_$timestamp.json"
$reportTxt  = Join-Path $baseDir "CN_LAB_PREFLIGHT_$timestamp.txt"

function Safe-Version {
    param([string]$Command, [string[]]$Args = @('--version'))
    try {
        $cmd = Get-Command $Command -ErrorAction Stop
        $out = & $cmd.Source @Args 2>&1 | Select-Object -First 3
        return [ordered]@{
            found = $true
            path = $cmd.Source
            version = ($out -join ' | ')
        }
    } catch {
        return [ordered]@{
            found = $false
            path = $null
            version = $null
        }
    }
}

function Find-StartApp {
    param([string]$Pattern)
    try {
        return @(Get-StartApps | Where-Object { $_.Name -match $Pattern } | Select-Object Name, AppID)
    } catch {
        return @()
    }
}

$os = Get-CimInstance Win32_OperatingSystem
$cs = Get-CimInstance Win32_ComputerSystem

$tools = [ordered]@{
    python = Safe-Version 'python' @('--version')
    py     = Safe-Version 'py' @('--version')
    git    = Safe-Version 'git' @('--version')
    node   = Safe-Version 'node' @('--version')
    npm    = Safe-Version 'npm' @('--version')
    pwsh   = Safe-Version 'pwsh' @('--version')
    powershell = [ordered]@{
        found = [bool](Get-Command powershell -ErrorAction SilentlyContinue)
        path = (Get-Command powershell -ErrorAction SilentlyContinue).Source
        version = $PSVersionTable.PSVersion.ToString()
    }
}

$apps = [ordered]@{
    mandrack = Find-StartApp 'Mandrack|M@NDR@CK'
    cn_crm_aysha = Find-StartApp 'CN CRM Premium|AYSHA'
    chatgpt = Find-StartApp '^ChatGPT|ChatGPT Classic'
    claude = Find-StartApp '^Claude$'
    copilot = Find-StartApp 'Copilot|GitHub Copilot'
    google_drive = Find-StartApp 'Google Drive'
    fing = Find-StartApp '^Fing$'
    inno_setup = Find-StartApp 'Inno Setup'
    quick_assist = Find-StartApp 'Assistência Rápida|Quick Assist'
    remote_desktop = Find-StartApp 'Conexão de Área de Trabalho Remota|Remote Desktop'
}

$network = [ordered]@{
    profiles = @(Get-NetConnectionProfile -ErrorAction SilentlyContinue | Select-Object Name, InterfaceAlias, NetworkCategory, IPv4Connectivity, IPv6Connectivity)
    ipv4 = @(Get-NetIPAddress -AddressFamily IPv4 -ErrorAction SilentlyContinue |
        Where-Object { $_.IPAddress -notlike '127.*' -and $_.IPAddress -notlike '169.254.*' } |
        Select-Object InterfaceAlias, IPAddress, PrefixLength)
    listeners = @(Get-NetTCPConnection -State Listen -ErrorAction SilentlyContinue |
        Where-Object { $_.LocalPort -in 3333,8000,8080,8765,5173,3000 } |
        Select-Object LocalAddress, LocalPort, OwningProcess)
    firewall_profiles = @(Get-NetFirewallProfile -ErrorAction SilentlyContinue | Select-Object Name, Enabled, DefaultInboundAction, DefaultOutboundAction)
}

$processHints = @()
foreach ($p in (Get-Process -ErrorAction SilentlyContinue)) {
    if ($p.ProcessName -match 'python|node|mandrack|cn|uvicorn|vite') {
        $processHints += [pscustomobject]@{
            ProcessName = $p.ProcessName
            Id = $p.Id
        }
    }
}

$result = [ordered]@{
    protocol = 'CN-RAIZ-LAB-PREFLIGHT-001'
    mode = 'READ_ONLY'
    production = 'NO-GO'
    timestamp = (Get-Date).ToString('o')
    machine = [ordered]@{
        computer_name = $env:COMPUTERNAME
        user_name = $env:USERNAME
        windows_caption = $os.Caption
        windows_version = $os.Version
        windows_build = $os.BuildNumber
        architecture = $os.OSArchitecture
        manufacturer = $cs.Manufacturer
        model = $cs.Model
        total_ram_gb = [math]::Round($cs.TotalPhysicalMemory / 1GB, 2)
    }
    tools = $tools
    start_apps = $apps
    network = $network
    process_hints = $processHints
    safety = [ordered]@{
        uninstall_performed = $false
        firewall_changed = $false
        process_killed = $false
        secrets_read = $false
        destructive_action = $false
    }
}

$result | ConvertTo-Json -Depth 8 | Set-Content -Path $reportJson -Encoding UTF8

$lines = @()
$lines += 'CN RAIZ / M@NDR@CK — LAB/APPS PREFLIGHT'
$lines += "Timestamp: $($result.timestamp)"
$lines += 'Mode: READ_ONLY'
$lines += 'Production: NO-GO'
$lines += ''
$lines += '=== TOOLS ==='
foreach ($k in $tools.Keys) {
    $v = $tools[$k]
    $lines += ("{0}: found={1}; path={2}; version={3}" -f $k, $v.found, $v.path, $v.version)
}
$lines += ''
$lines += '=== START APPS ==='
foreach ($k in $apps.Keys) {
    $names = @($apps[$k] | ForEach-Object { $_.Name }) -join ', '
    if ([string]::IsNullOrWhiteSpace($names)) { $names = 'NOT_FOUND' }
    $lines += ("{0}: {1}" -f $k, $names)
}
$lines += ''
$lines += '=== SELECTED LISTENERS ==='
foreach ($l in $network.listeners) {
    $lines += ("{0}:{1} pid={2}" -f $l.LocalAddress, $l.LocalPort, $l.OwningProcess)
}
$lines += ''
$lines += '=== SAFETY ==='
$lines += 'uninstall_performed=false'
$lines += 'firewall_changed=false'
$lines += 'process_killed=false'
$lines += 'secrets_read=false'
$lines += 'destructive_action=false'

$lines | Set-Content -Path $reportTxt -Encoding UTF8

$jsonHash = (Get-FileHash -Algorithm SHA256 -Path $reportJson).Hash
$txtHash  = (Get-FileHash -Algorithm SHA256 -Path $reportTxt).Hash

Write-Host ''
Write-Host 'CN RAIZ PRE-FLIGHT CONCLUIDO (READ-ONLY)'
Write-Host "JSON: $reportJson"
Write-Host "SHA256 JSON: $jsonHash"
Write-Host "TXT:  $reportTxt"
Write-Host "SHA256 TXT:  $txtHash"
Write-Host ''
Write-Host 'Envie os dois arquivos ou cole o conteúdo do TXT para o próximo checkpoint.'
