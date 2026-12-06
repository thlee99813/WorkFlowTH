[CmdletBinding()]
param([string]$Project)

function Test-UnityRoot([string]$Path) {
    return [IO.Directory]::Exists((Join-Path $Path 'Assets')) -and
        [IO.Directory]::Exists((Join-Path $Path 'Packages')) -and
        [IO.File]::Exists((Join-Path $Path 'ProjectSettings/ProjectVersion.txt'))
}

function Find-UnityRoot([string]$Workspace, [string]$Name) {
    if (!$Name -and (Test-UnityRoot $Workspace)) { return $Workspace }
    $children = @(Get-ChildItem -LiteralPath $Workspace -Directory | Where-Object {
        !($_.Attributes -band [IO.FileAttributes]::ReparsePoint) -and
        (!$Name -or $_.Name -eq $Name) -and (Test-UnityRoot $_.FullName)
    })
    if ($children.Count -eq 1) { return $children[0].FullName }
    if ($Name) { throw "바로 아래에서 Unity 프로젝트를 찾지 못했어. $Name" }
    if ($children.Count -gt 1) {
        Write-Warning "Unity 프로젝트가 여러 개야. ConnectUnity.ps1 -Project 폴더명으로 선택해 줘. $($children.Name -join ', ')"
    }
}

# 설치기에서도 동일한 탐색과 경로 검사를 사용한다.
function Assert-SafeTarget([string]$Root, [string]$Path) {
    $itemPath = $Path
    while ($itemPath -ne $Root) {
        $item = Get-Item -LiteralPath $itemPath -Force -ErrorAction SilentlyContinue
        if ($item) {
            if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) {
                throw "설치 경로에 링크가 있어. 대상을 먼저 확인해 줘. 경로: $itemPath"
            }
            if ($itemPath -ne $Path -and -not $item.PSIsContainer) {
                throw "이 위치에 폴더가 필요해. 경로: $itemPath"
            }
        }
        $itemPath = [IO.Path]::GetDirectoryName($itemPath)
        if (!$itemPath) { throw "설치 경로가 프로젝트 밖에 있어. 경로: $Path" }
    }
}

if ($MyInvocation.InvocationName -eq '.') { return }
$ErrorActionPreference = 'Stop'
$workspace = Split-Path -Parent $PSScriptRoot
$unity = Find-UnityRoot $workspace $Project
if (!$unity) { Write-Host 'Unity 연결 보류. 기획과 아트 작업은 계속할 수 있어.'; return }

$copies = @()
foreach ($name in 'WorkFlowTH.Lint.dll.meta','WorkFlowTH.Lint.dll') {
    $source = Join-Path $PSScriptRoot "Local/Unity/$name"
    $target = Join-Path $unity "Assets/$name"
    Assert-SafeTarget $workspace $source
    Assert-SafeTarget $workspace $target
    if ([IO.Directory]::Exists($target)) { throw "파일 경로에 폴더가 있어. $target" }
    if ([IO.File]::Exists($target)) {
        if ([IO.File]::Exists($source) -and
            ![Collections.StructuralComparisons]::StructuralEqualityComparer.Equals(
                [IO.File]::ReadAllBytes($source), [IO.File]::ReadAllBytes($target))) {
            throw "기존 파일을 보존했어. Setup에서 업데이트 여부를 확인해 줘. $target"
        }
        continue
    }
    if (![IO.File]::Exists($source)) { throw "린터 원본이 없어. 작업 폴더에 Setup을 다시 실행해 줘. $name" }
    $copies += @{ Source = $source; Target = $target }
}
foreach ($copy in $copies) { [IO.File]::Copy($copy.Source, $copy.Target, $false) }
Write-Host "Unity 연결 완료. $unity (추가한 파일 $($copies.Count)개)"
