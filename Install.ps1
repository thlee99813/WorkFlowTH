[CmdletBinding()]
param([string]$ProjectPath = $env:WORKFLOWTH_TARGET)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$utf8 = New-Object System.Text.UTF8Encoding($false)
[Console]::OutputEncoding = $utf8

function Read-ComparableText([string]$Path) {
    return [IO.File]::ReadAllText($Path).Replace("`r`n", "`n")
}

function Assert-SafeTarget([string]$Root, [string]$Path) {
    # 경로를 한 단계씩 확인해 정션과 끊어진 링크도 감지한다.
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
        if (-not $itemPath) { throw "설치 경로가 프로젝트 밖에 있어. 경로: $Path" }
    }
}

function Add-ExcludeRule([string]$Path, [string]$Pattern) {
    [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($Path))
    $stream = [IO.File]::Open($Path, 'OpenOrCreate', 'ReadWrite', 'None')
    try {
        $reader = [IO.StreamReader]::new($stream, $utf8, $true, 1024, $true)
        try { $existing = $reader.ReadToEnd() } finally { $reader.Dispose() }
        if (($existing -split '\r?\n') -ccontains $Pattern) { return }
        $line = $Pattern + "`n"
        if ($existing.Length -gt 0 -and -not $existing.EndsWith("`n")) {
            $line = "`n" + $line
        }
        $stream.Position = $stream.Length
        $bytes = $utf8.GetBytes($line)
        $stream.Write($bytes, 0, $bytes.Length)
    } finally { $stream.Dispose() }
}

function Publish-File([string]$Path, [byte[]]$Bytes) {
    $directory = [IO.Path]::GetDirectoryName($Path)
    [void][IO.Directory]::CreateDirectory($directory)
    $staged = [IO.Path]::Combine($directory, [IO.Path]::GetRandomFileName())
    try {
        [IO.File]::WriteAllBytes($staged, $Bytes)
        [IO.File]::Move($staged, $Path)
    } finally {
        if ([IO.File]::Exists($staged)) { [IO.File]::Delete($staged) }
    }
}

try {
    if ([string]::IsNullOrWhiteSpace($ProjectPath)) {
        $ProjectPath = (Read-Host 'Unity 프로젝트 폴더 경로를 입력해 줘').Trim().Trim('"')
    }
    if (-not $ProjectPath) { throw 'Unity 프로젝트 폴더를 지정해 줘.' }
    $root = (Get-Item -LiteralPath $ProjectPath).FullName
    if ($root.Length -gt [IO.Path]::GetPathRoot($root).Length) {
        $root = $root.TrimEnd('\', '/')
    }
    foreach ($folder in 'Assets', 'Packages') {
        if (-not [IO.Directory]::Exists((Join-Path $root $folder))) {
            throw "Unity 프로젝트 루트를 선택해 줘. 필요한 폴더를 찾을 수 없어: $folder"
        }
    }
    if (-not [IO.File]::Exists((Join-Path $root 'ProjectSettings/ProjectVersion.txt'))) {
        throw 'ProjectSettings/ProjectVersion.txt 파일을 찾을 수 없어.'
    }
    $inTree = git -C $root rev-parse --is-inside-work-tree
    if ($LASTEXITCODE -ne 0 -or $inTree -ne 'true') { throw 'Git 작업 트리 안에 있는 Unity 프로젝트를 선택해 줘.' }
    $prefix = git -C $root rev-parse --show-prefix
    if ($LASTEXITCODE -ne 0) { throw 'Git 저장소에서 프로젝트의 상대 경로를 확인할 수 없어.' }
    $exclude = git -C $root rev-parse --path-format=absolute --git-path info/exclude
    if ($LASTEXITCODE -ne 0) { throw 'Git 저장소의 제외 규칙 파일 위치를 찾을 수 없어.' }

    $tracked = git -C $root --literal-pathspecs ls-files -- WorkFlowTH/Local
    if ($LASTEXITCODE -ne 0) { throw 'Git에서 추적하는 파일 목록을 확인할 수 없어.' }
    if ($tracked) { throw 'Git이 WorkFlowTH/Local 안의 파일을 이미 추적하고 있어. 설치 전에 해당 파일을 확인해 줘.' }

    $inputRoot = ([string]$prefix).TrimEnd('/')
    if (-not $inputRoot) { $inputRoot = '.' }
    $dispatcher = Join-Path $PSScriptRoot 'Hooks/pre-commit'
    $dispatcherText = Read-ComparableText $dispatcher
    $hookPath = git -C $root rev-parse --path-format=absolute --git-path hooks/pre-commit
    if ($LASTEXITCODE -ne 0) { throw 'Git pre-commit 위치를 찾을 수 없어.' }
    $customHooks = git -C $root config --get core.hooksPath
    if ($LASTEXITCODE -gt 1) { throw 'Git Hook 설정을 읽을 수 없어.' }
    $manualHook = ($null -ne $customHooks) -or ([IO.File]::Exists($hookPath) -and (Read-ComparableText $hookPath) -cne $dispatcherText)

    $source = Join-Path $PSScriptRoot 'ProjectFiles'
    if (-not [IO.File]::Exists((Join-Path $source 'AGENTS.md'))) { throw '배포 폴더에서 ProjectFiles/AGENTS.md를 찾을 수 없어.' }
    $pending = @()
    $conflicts = @()
    foreach ($file in Get-ChildItem -LiteralPath $source -File -Recurse -Force) {
        $relative = $file.FullName.Substring($source.Length + 1)
        $target = Join-Path $root $relative
        Assert-SafeTarget $root $target
        if ([IO.File]::Exists($target)) {
            if ($relative.Replace('\', '/') -ceq 'WorkFlowTH/Specs/Map.md') { continue }
            if ($file.Extension -eq '.dll') {
                $matchesSource = [Collections.StructuralComparisons]::StructuralEqualityComparer.Equals(
                    [IO.File]::ReadAllBytes($file.FullName), [IO.File]::ReadAllBytes($target))
            } else {
                $matchesSource = (Read-ComparableText $file.FullName) -ceq (Read-ComparableText $target)
            }
            if (-not $matchesSource) {
                $conflicts += $relative
            }
        } elseif ([IO.Directory]::Exists($target)) {
            $conflicts += $relative
        } else {
            $pending += [pscustomobject]@{ Source = $file.FullName; Target = $target; Name = $relative }
        }
    }
    if ($conflicts.Count) {
        throw ("기존 공유 파일이 배포본과 충돌해. 아래 경로를 확인한 뒤 다시 실행해 줘." + [Environment]::NewLine + ($conflicts -join [Environment]::NewLine))
    }

    $localAgent = Join-Path $root 'WorkFlowTH/Local/LocalAgent.md'
    $localTemp = Join-Path $root 'WorkFlowTH/Local/Temp'
    Assert-SafeTarget $root $localAgent
    Assert-SafeTarget $root $localTemp
    if ([IO.Directory]::Exists($localAgent) -or [IO.File]::Exists($localTemp)) {
        throw 'LocalAgent.md는 파일이어야 하고 Local/Temp는 폴더여야 해.'
    }

    # 프로젝트가 하위 폴더에 있어도 info/exclude 규칙은 Git 저장소 루트를 기준으로 작성한다.
    $pattern = '/' + ([string]$prefix).Replace('[', '\[').Replace('*', '\*').Replace('?', '\?') + 'WorkFlowTH/Local/'
    Add-ExcludeRule $exclude $pattern
    git -C $root check-ignore -q -- WorkFlowTH/Local/
    if ($LASTEXITCODE -ne 0) { throw '다른 Git 규칙 때문에 개인 폴더가 제외되지 않았어. 제외 규칙을 확인해 줘.' }

    Write-Host "설치 대상: $root"
    foreach ($entry in $pending) {
        Publish-File $entry.Target ([IO.File]::ReadAllBytes($entry.Source))
        Write-Host "설치한 파일: $($entry.Name)"
    }
    if ($manualHook) {
        Write-Warning "기존 Hook 설정을 유지했어. 구 Input 차단을 활성화하려면 기존 pre-commit의 성공 경로에 검사 호출을 추가해. README의 '기존 Git Hook'을 확인해. 프로젝트 경로: $inputRoot"
    } else {
        $registered = @(git -C $root config --local --get-all workflowth.inputRoot)
        if ($LASTEXITCODE -gt 1) { throw '입력 Hook 프로젝트 목록을 읽을 수 없어.' }
        if ($registered -cnotcontains $inputRoot) {
            git -C $root config --local --add workflowth.inputRoot $inputRoot
            if ($LASTEXITCODE -ne 0) { throw '입력 Hook 프로젝트를 등록할 수 없어.' }
        }
        if (-not [IO.File]::Exists($hookPath)) { Publish-File $hookPath ($utf8.GetBytes($dispatcherText)) }
        Write-Host 'Git pre-commit 구 Input 검사를 활성화했어.'
    }
    [void][IO.Directory]::CreateDirectory($localTemp)
    if (-not [IO.File]::Exists($localAgent)) {
        Publish-File $localAgent ($utf8.GetBytes("# 개인 지침`n`n이 게임 프로젝트에서 계속 적용할 개인 지침을 기록한다.`n"))
        Write-Host '개인 지침 파일을 만들었어. 경로: WorkFlowTH/Local/LocalAgent.md'
    }
    Write-Host "설치 완료. 새로 설치한 공유 파일은 $($pending.Count)개야. 기존 개인 파일은 보존했어."
    exit 0
} catch {
    [Console]::Error.WriteLine("WorkFlowTH 설치 실패. " + $_.Exception.Message)
    exit 1
}
