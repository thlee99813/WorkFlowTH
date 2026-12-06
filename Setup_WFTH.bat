@echo off
setlocal DisableDelayedExpansion
set "WORKFLOWTH_TARGET=%~1"
set "WORKFLOWTH_SETUP=%~f0"
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -Command "$s=[IO.File]::ReadAllText($env:WORKFLOWTH_SETUP); & ([scriptblock]::Create(($s -split '(?m)^:powershell\r?$',2)[1]))"
set "result=%errorlevel%"
exit /b %result%

:powershell
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)
try {
    $dir = Split-Path -Parent $env:WORKFLOWTH_SETUP
    $target = $env:WORKFLOWTH_TARGET
    $download = ![IO.File]::Exists((Join-Path $dir 'ProjectFiles/AGENTS.md')) -or
        ![IO.File]::Exists((Join-Path $dir 'Install.ps1')) -or
        ![IO.File]::Exists((Join-Path $dir 'PreviousRelease.json'))
    if ($download -and !$target) { $target = $dir }
    Write-Host 'WorkFlowTH | 설치 및 업데이트'
    while ($true) {
        if (!$target) { $target = ([string](Read-Host '작업 폴더 또는 Unity 프로젝트 폴더 경로 입력 ')).Trim().Trim('"') }
        if (!$target) { Write-Host '설치 취소'; exit 0 }
        $item = Get-Item -LiteralPath $target -Force -ErrorAction SilentlyContinue
        if (!$item -or !$item.PSIsContainer -or $item.PSProvider.Name -ne 'FileSystem') {
            throw "폴더를 찾을 수 없습니다. $target"
        }
        $target = $item.FullName.TrimEnd('\','/')
        if (!$item.Parent -or (!$download -and $target -eq $dir)) { throw '설치 대상 오류. 드라이브 루트 및 배포 폴더 선택 불가.' }
        Write-Host ""
        Write-Host "설치 대상 : $target"
        if ($download) { Write-Host '배포 원본 : GitHub / thlee99813/WorkFlowTH (main)' }
        else { Write-Host "배포 원본 : $dir" }
        $answer = ([string](Read-Host '설치 진행 [Y] / 경로 변경 [C] / 취소 [N, Enter] ')).Trim()
        if ($answer -eq 'Y') { break }
        if ($answer -ne 'C') { Write-Host '설치 취소'; exit 0 }
        $target = $null
    }
    if ($download) {
        $cache = Join-Path $env:LOCALAPPDATA 'WorkFlowTH/Releases'
        $stage = Join-Path $cache ([guid]::NewGuid().ToString('N'))
        [void][IO.Directory]::CreateDirectory($stage)
        try {
            $url = 'https://codeload.github.com/thlee99813/WorkFlowTH/zip/refs/heads/main'
            Write-Host '배포 파일 다운로드 중...'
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
                    if (![IO.File]::Exists((Join-Path $source $file))) { throw "배포 파일 누락. $file" }
                }
                [IO.Directory]::Move($source, $dir)
            }
        } finally {
            Remove-Item -LiteralPath $stage -Recurse -Force
        }
    }
    & (Join-Path $dir 'Install.ps1') -ProjectPath $target -ConfirmedPath $target
    exit $LASTEXITCODE
} catch {
    [Console]::Error.WriteLine("설치 실패. " + $_.Exception.Message)
    exit 1
} finally {
    if (![Console]::IsInputRedirected) { [void](Read-Host '종료하려면 Enter 키 입력 ') }
}
