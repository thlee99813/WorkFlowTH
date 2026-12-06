@echo off
setlocal DisableDelayedExpansion
set "WORKFLOWTH_TARGET=%~1"
set "WORKFLOWTH_SETUP=%~f0"
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -Command "$s=[IO.File]::ReadAllText($env:WORKFLOWTH_SETUP); & ([scriptblock]::Create(($s -split '(?m)^:powershell\r?$',2)[1]))"
set "result=%errorlevel%"
if not defined WORKFLOWTH_TARGET pause
exit /b %result%

:powershell
$ErrorActionPreference = 'Stop'
try {
    $dir = Split-Path -Parent $env:WORKFLOWTH_SETUP
    $target = $env:WORKFLOWTH_TARGET
    if (![IO.File]::Exists((Join-Path $dir 'ProjectFiles/AGENTS.md')) -or
        ![IO.File]::Exists((Join-Path $dir 'Install.ps1')) -or
        ![IO.File]::Exists((Join-Path $dir 'PreviousRelease.json'))) {
        if (!$target) { $target = $dir }
        $cache = Join-Path $env:LOCALAPPDATA 'WorkFlowTH/Releases'
        $stage = Join-Path $cache ([guid]::NewGuid().ToString('N'))
        [void][IO.Directory]::CreateDirectory($stage)
        try {
            $url = 'https://codeload.github.com/thlee99813/WorkFlowTH/zip/refs/heads/main'
            Write-Host "WorkFlowTH 다운로드 중... $url"
            [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
            $zip = Join-Path $stage 'main.zip'
            $ProgressPreference = 'SilentlyContinue'
            Invoke-WebRequest -UseBasicParsing -Uri $url -OutFile $zip -TimeoutSec 90
            $sha = [Security.Cryptography.SHA256]::Create()
            try { $id = [BitConverter]::ToString($sha.ComputeHash([IO.File]::ReadAllBytes($zip))).Replace('-', '') }
            finally { $sha.Dispose() }
            $dir = Join-Path $cache $id
            if (![IO.Directory]::Exists($dir)) {
                Add-Type -AssemblyName System.IO.Compression.FileSystem
                [IO.Compression.ZipFile]::ExtractToDirectory($zip, $stage)
                $source = Join-Path $stage 'WorkFlowTH-main'
                foreach ($file in 'Install.ps1','PreviousRelease.json','ProjectFiles/WorkFlowTH/ConnectUnity.ps1','Tools/Aseprite/server.mjs') {
                    if (![IO.File]::Exists((Join-Path $source $file))) { throw "GitHub 배포본에 필요한 파일이 없어. $file" }
                }
                [IO.Directory]::Move($source, $dir)
            }
        } finally {
            Remove-Item -LiteralPath $stage -Recurse -Force
        }
    }
    & (Join-Path $dir 'Install.ps1') -ProjectPath $target
    exit $LASTEXITCODE
} catch {
    [Console]::Error.WriteLine("WorkFlowTH Setup 실패. " + $_.Exception.Message)
    exit 1
}
