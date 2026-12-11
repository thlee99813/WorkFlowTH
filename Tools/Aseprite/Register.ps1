# Optional per-user integration. Keep machine paths out of the Unity repository.
$ErrorActionPreference = 'Stop'

function Find-Application([string]$Name, [string[]]$Fallbacks) {
    $app = Get-Command -Name $Name -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($app) { return $app.Source }
    foreach ($path in $Fallbacks) {
        if ([IO.File]::Exists($path)) { return $path }
    }
}

function Find-Aseprite {
    if ($env:ASEPRITE_PATH) {
        if ([IO.File]::Exists($env:ASEPRITE_PATH)) { return [IO.Path]::GetFullPath($env:ASEPRITE_PATH) }
        Write-Warning 'ASEPRITE_PATH 경로 확인 실패. 기본 설치 위치 검색 중.'
    }
    $app = Find-Application 'aseprite.exe' @(
        "$env:ProgramFiles\Aseprite\Aseprite.exe"
        "${env:ProgramFiles(x86)}\Aseprite\Aseprite.exe"
        "$env:LOCALAPPDATA\Programs\Aseprite\Aseprite.exe"
        "$env:LOCALAPPDATA\Aseprite\Aseprite.exe"
    )
    if ($app) { return $app }
    $steam = @(
        "${env:ProgramFiles(x86)}\Steam"
        "$env:ProgramFiles\Steam"
        try { Get-ItemPropertyValue 'HKCU:\Software\Valve\Steam' SteamPath -ErrorAction Stop } catch {}
        try { Get-ItemPropertyValue 'HKLM:\SOFTWARE\WOW6432Node\Valve\Steam' InstallPath -ErrorAction Stop } catch {}
    )
    foreach ($base in ($steam | Where-Object { $_ } | Select-Object -Unique)) {
        $paths = @($base)
        $vdf = Join-Path $base 'steamapps\libraryfolders.vdf'
        foreach ($line in (Get-Content -LiteralPath $vdf -Encoding utf8 -ErrorAction SilentlyContinue)) {
            if ($line -match '^\s*"path"\s+"([^"]+)"') { $paths += $Matches[1].Replace('\\','\') }
        }
        foreach ($library in $paths) {
            $exe = Join-Path $library 'steamapps\common\Aseprite\Aseprite.exe'
            if ([IO.File]::Exists($exe)) { return $exe }
        }
    }
}

function Find-Node {
    $nodes = @(
        "$env:USERPROFILE\.cache\codex-runtimes\codex-primary-runtime\dependencies\node\bin\node.exe"
        "$env:ProgramFiles\nodejs\node.exe"
        "$env:LOCALAPPDATA\Programs\nodejs\node.exe"
        Get-Command node.exe -CommandType Application -All -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Source
    )
    foreach ($exe in ($nodes | Select-Object -Unique)) {
        if (![IO.File]::Exists($exe)) { continue }
        try {
            $version = & $exe --version 2>$null
            if ($LASTEXITCODE -eq 0 -and $version -match '^v(\d+)\.' -and [int]$Matches[1] -ge 22) { return $exe }
        } catch { continue }
    }
}

function Register-Server([string]$Client, [string]$Cli) {
    if (!$Cli) { Write-Host "Aseprite MCP : 변경 없음. $Client CLI를 찾을 수 없습니다."; return }
    # Native CLIs may write diagnostics on stderr even on success (Windows PowerShell).
    $ErrorActionPreference = 'Continue'
    if ($Client -eq 'Codex') {
        $raw = & $Cli mcp list --json 2>$null | Out-String
        if ($LASTEXITCODE -ne 0 -or $raw.Trim() -notmatch '^\[') { throw 'MCP 목록 조회 실패.' }
        $servers = ConvertFrom-Json -InputObject $raw -ErrorAction Stop
        $exists = @($servers | Where-Object { $_ -and $_.name -eq 'aseprite' }).Count -gt 0
        $add = @('mcp', 'add', 'aseprite', '--')
    } else {
        $response = & $Cli mcp get aseprite 2>&1 | Out-String
        $exists = $LASTEXITCODE -eq 0
        if (!$exists -and $response -notmatch '(?i)no (?:MCP )?server (?:found|named)|server .?aseprite.? (?:not found|does not exist)') {
            throw '기존 MCP 등록 상태 확인 실패.'
        }
        $add = @('mcp', 'add', '--scope', 'user', '--transport', 'stdio', 'aseprite', '--')
    }
    if ($exists) { Write-Host "$Client Aseprite MCP : 기존 설정 유지."; return }
    $add += @($node, $server, $aseprite)
    & $Cli @add *> $null
    if ($LASTEXITCODE -ne 0) { throw '사용자 설정 등록 실패.' }
    Write-Host "$Client Aseprite MCP : 등록 완료. 앱 재시작 필요."
}

$server = Join-Path $PSScriptRoot 'server.mjs'
if (![IO.File]::Exists($server) -or ![IO.File]::Exists((Join-Path $PSScriptRoot 'pixel-art.lua'))) {
    throw 'Aseprite 서버 파일 누락.'
}
$aseprite = Find-Aseprite
if (!$aseprite) { Write-Host 'Aseprite MCP : 변경 없음. Aseprite 설치 후 재실행 필요.'; return }
$node = Find-Node
if (!$node) { Write-Host 'Aseprite MCP : 변경 없음. Node.js 22 이상 필요.'; return }
$clients = [ordered]@{
    'Codex' = Find-Application 'codex' @("$env:LOCALAPPDATA\Programs\OpenAI\Codex\bin\codex.exe", "$env:APPDATA\npm\codex.cmd")
    'Claude Code' = Find-Application 'claude' @("$env:USERPROFILE\.local\bin\claude.exe", "$env:APPDATA\npm\claude.cmd")
}
foreach ($client in $clients.Keys) {
    try { Register-Server $client $clients[$client] }
    catch { Write-Warning "$client Aseprite MCP 등록 보류. $($_.Exception.Message)" }
}
