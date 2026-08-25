# CN RAIZ / M@NDR@CK — LAB/APPS PREFLIGHT v2 (READ-ONLY)
# Inventário seguro do Windows com progresso visível e timeout por etapa.
# NÃO altera firewall, NÃO desinstala apps, NÃO encerra processos, NÃO lê segredos.

$ErrorActionPreference = 'Continue'
$ProgressPreference = 'SilentlyContinue'

$timestamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$baseDir = Join-Path $env:USERPROFILE 'Documents\CN_RAIZ\LAB_PREFLIGHT'
New-Item -ItemType Directory -Force -Path $baseDir | Out-Null
$reportJson = Join-Path $baseDir "CN_LAB_PREFLIGHT_$timestamp.json"
$reportTxt  = Join-Path $baseDir "CN_LAB_PREFLIGHT_$timestamp.txt"

function Invoke-Probe {
    param(
        [Parameter(Mandatory=$true)][string]$Name,
        [Parameter(Mandatory=$true)][scriptblock]$Script,
        [int]$TimeoutSec = 8
    )

    Write-Host ("[CN] {0} ..." -f $Name)
    $job = $null
    try {
        $job = Start-Job -ScriptBlock $Script
        $done = Wait-Job -Job $job -Timeout $TimeoutSec
        if (-not $done) {
            Stop-Job -Job $job -ErrorAction SilentlyContinue | Out-Null
            Write-Host ("[CN] {0}: TIMEOUT ({1}s)" -f $Name, $TimeoutSec) -ForegroundColor Yellow
            return [ordered]@{ status='TIMEOUT'; data=$null; error="timeout_${TimeoutSec}s" }
        }
        $data = Receive-Job -Job $job -ErrorAction Stop
        Write-Host ("[CN] {0}: OK" -f $Name) -ForegroundColor Green
        return [ordered]@{ status='PASS'; data=@($data); error=$null }
    }
    catch {
        Write-Host ("[CN] {0}: FAIL - {1}" -f $Name, $_.Exception.Message) -ForegroundColor Yellow
        return [ordered]@{ status='FAIL'; data=$null; error=$_.Exception.Message }
    }
    finally {
        if ($job) { Remove-Job -Job $job -Force -ErrorAction SilentlyContinue | Out-Null }
    }
}

Write-Host ''
Write-Host '============================================='
Write-Host ' CN RAIZ / M@NDR@CK — LAB PREFLIGHT v2'
Write-Host ' MODE: READ_ONLY | PRODUCTION: NO-GO'
Write-Host '============================================='
Write-Host ''

$machineProbe = Invoke-Probe -Name 'Sistema basico' -TimeoutSec 6 -Script {
    $os = Get-CimInstance Win32_OperatingSystem -OperationTimeoutSec 4 -ErrorAction Stop
    $cs = Get-CimInstance Win32_ComputerSystem -OperationTimeoutSec 4 -ErrorAction Stop
    [pscustomobject]@{
        computer_name = $env:COMPUTERNAME
        windows_caption = $os.Caption
        windows_version = $os.Version
        windows_build = $os.BuildNumber
        architecture = $os.OSArchitecture
        manufacturer = $cs.Manufacturer
        model = $cs.Model
        total_ram_gb = [math]::Round($cs.TotalPhysicalMemory / 1GB, 2)
    }
}

$toolsProbe = Invoke-Probe -Name 'Ferramentas de desenvolvimento' -TimeoutSec 10 -Script {
    function OneVersion([string]$cmd,[string[]]$args) {
        try {
            $c = Get-Command $cmd -ErrorAction Stop
            $o = & $c.Source @args 2>&1 | Select-Object -First 3
            [pscustomobject]@{ name=$cmd; found=$true; path=$c.Source; version=($o -join ' | ') }
        } catch {
            [pscustomobject]@{ name=$cmd; found=$false; path=$null; version=$null }
        }
    }
    OneVersion 'python' @('--version')
    OneVersion 'py' @('--version')
    OneVersion 'git' @('--version')
    OneVersion 'node' @('--version')
    OneVersion 'npm' @('--version')
    OneVersion 'pwsh' @('--version')
    [pscustomobject]@{ name='powershell'; found=$true; path=(Get-Command powershell).Source; version=$PSVersionTable.PSVersion.ToString() }
}

$appsProbe = Invoke-Probe -Name 'Aplicativos observados no Start Menu' -TimeoutSec 8 -Script {
    $patterns = [ordered]@{
        mandrack='Mandrack|M@NDR@CK'
        cn_crm_aysha='CN CRM Premium|AYSHA'
        chatgpt='^ChatGPT|ChatGPT Classic'
        claude='^Claude$'
        copilot='Copilot|GitHub Copilot'
        google_drive='Google Drive'
        fing='^Fing$'
        inno_setup='Inno Setup'
        quick_assist='Assistência Rápida|Quick Assist'
        remote_desktop='Conexão de Área de Trabalho Remota|Remote Desktop'
    }
    $all = @(Get-StartApps -ErrorAction Stop)
    foreach ($k in $patterns.Keys) {
        $matches = @($all | Where-Object { $_.Name -match $patterns[$k] } | Select-Object Name,AppID)
        [pscustomobject]@{ key=$k; matches=$matches }
    }
}

$networkProbe = Invoke-Probe -Name 'Rede local e listeners selecionados' -TimeoutSec 8 -Script {
    $ips = @(Get-NetIPAddress -AddressFamily IPv4 -ErrorAction SilentlyContinue |
        Where-Object { $_.IPAddress -notlike '127.*' -and $_.IPAddress -notlike '169.254.*' } |
        Select-Object InterfaceAlias,IPAddress,PrefixLength)
    $listeners = @(Get-NetTCPConnection -State Listen -ErrorAction SilentlyContinue |
        Where-Object { $_.LocalPort -in 3333,8000,8080,8765,5173,3000 } |
        Select-Object LocalAddress,LocalPort,OwningProcess)
    [pscustomobject]@{ ipv4=$ips; listeners=$listeners }
}

$processProbe = Invoke-Probe -Name 'Processos relevantes (somente nomes/PID)' -TimeoutSec 6 -Script {
    @(Get-Process -ErrorAction SilentlyContinue |
        Where-Object { $_.ProcessName -match 'python|node|mandrack|uvicorn|vite' } |
        Select-Object ProcessName,Id)
}

$result = [ordered]@{
    protocol = 'CN-RAIZ-LAB-PREFLIGHT-002'
    mode = 'READ_ONLY'
    production = 'NO-GO'
    timestamp = (Get-Date).ToString('o')
    probes = [ordered]@{
        machine = $machineProbe
        tools = $toolsProbe
        start_apps = $appsProbe
        network = $networkProbe
        processes = $processProbe
    }
    safety = [ordered]@{
        uninstall_performed = $false
        firewall_changed = $false
        process_killed = $false
        secrets_read = $false
        destructive_action = $false
    }
}

$result | ConvertTo-Json -Depth 12 | Set-Content -Path $reportJson -Encoding UTF8

$lines = @()
$lines += 'CN RAIZ / M@NDR@CK — LAB/APPS PREFLIGHT v2'
$lines += "Timestamp: $($result.timestamp)"
$lines += 'Mode: READ_ONLY'
$lines += 'Production: NO-GO'
$lines += ''
$lines += '=== PROBES ==='
foreach ($k in $result.probes.Keys) {
    $p = $result.probes[$k]
    $lines += ("{0}: {1}{2}" -f $k, $p.status, $(if($p.error){"; error=$($p.error)"}else{''}))
}
$lines += ''
$lines += '=== TOOLS ==='
if ($toolsProbe.status -eq 'PASS') {
    foreach ($t in $toolsProbe.data) {
        $lines += ("{0}: found={1}; path={2}; version={3}" -f $t.name,$t.found,$t.path,$t.version)
    }
}
$lines += ''
$lines += '=== START APPS ==='
if ($appsProbe.status -eq 'PASS') {
    foreach ($a in $appsProbe.data) {
        $names = @($a.matches | ForEach-Object { $_.Name }) -join ', '
        if ([string]::IsNullOrWhiteSpace($names)) { $names='NOT_FOUND' }
        $lines += ("{0}: {1}" -f $a.key,$names)
    }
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
Write-Host '============================================='
Write-Host ' CN RAIZ PRE-FLIGHT CONCLUIDO (READ-ONLY)'
Write-Host '=============================================' -ForegroundColor Green
Write-Host "JSON: $reportJson"
Write-Host "SHA256 JSON: $jsonHash"
Write-Host "TXT:  $reportTxt"
Write-Host "SHA256 TXT:  $txtHash"
Write-Host ''
Write-Host 'Envie os dois arquivos ou cole o conteudo do TXT para o proximo checkpoint.'
