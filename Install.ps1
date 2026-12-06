[CmdletBinding()]
param([string]$ProjectPath = $env:WORKFLOWTH_TARGET)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$utf8 = New-Object System.Text.UTF8Encoding($false)
[Console]::OutputEncoding = $utf8

function Read-ComparableText([string]$Path) {
    return [IO.File]::ReadAllText($Path).Replace("`r`n", "`n")
}

function Get-ReleaseHash([string]$Path) {
    $sha = [Security.Cryptography.SHA256]::Create()
    try {
        if ([IO.Path]::GetExtension($Path) -in '.dll', '.exe', '.png') {
            $bytes = [IO.File]::ReadAllBytes($Path)
        } else {
            $bytes = $utf8.GetBytes((Read-ComparableText $Path))
        }
        return [BitConverter]::ToString($sha.ComputeHash($bytes)).Replace('-', '').ToLowerInvariant()
    } finally { $sha.Dispose() }
}

. (Join-Path $PSScriptRoot 'ProjectFiles/WorkFlowTH/ConnectUnity.ps1')

function Install-PixelSnapper([string]$Root) {
    $sourceDir = Join-Path $PSScriptRoot 'Tools/PixelSnapper'
    $destination = Join-Path $Root 'WorkFlowTH/Local/Tools/PixelSnapper/1.0.0'
    foreach ($name in 'LICENSE', 'THIRD-PARTY.txt', 'spritefusion-pixel-snapper.exe') {
        $sourcePath = Join-Path $sourceDir $name
        $target = Join-Path $destination $name
        Assert-SafeTarget $Root $target
        if ([IO.File]::Exists($target)) {
            if ((Get-ReleaseHash $target) -eq (Get-ReleaseHash $sourcePath)) { continue }
            throw "기존 파일이 달라서 보존했어. 경로: $target"
        }
        Publish-File $target ([IO.File]::ReadAllBytes($sourcePath)) ''
    }
    Write-Host 'Pixel Snapper 1.0.0 준비 완료 (Windows x64).'
}

function Merge-ProjectHooks([string]$Existing, [string]$Incoming) {
    $config = Read-ComparableText $Existing | ConvertFrom-Json
    $group = (Read-ComparableText $Incoming | ConvertFrom-Json).hooks.PreToolUse[0]
    if (!$config -or !$config.PSObject.Properties['hooks'] -or $config.hooks -isnot [pscustomobject]) {
        throw "Codex Hook 설정의 hooks 객체를 확인해 줘: $Existing"
    }
    $events = $config.hooks.PSObject.Properties['PreToolUse']
    if (!$events) {
        $config.hooks | Add-Member -NotePropertyName PreToolUse -NotePropertyValue @($group)
    } else {
        if ($events.Value -isnot [array]) { throw "PreToolUse에 Hook 배열이 필요해: $Existing" }
        foreach ($entry in $events.Value) {
            if (($entry | ConvertTo-Json -Depth 100 -Compress) -ceq ($group | ConvertTo-Json -Depth 100 -Compress)) { return }
        }
        $events.Value = @($events.Value) + $group
    }
    return ,$utf8.GetBytes(($config | ConvertTo-Json -Depth 100) + "`n")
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

function Publish-File([string]$Path, [byte[]]$Bytes, [string]$PreviousHash) {
    $directory = [IO.Path]::GetDirectoryName($Path)
    [void][IO.Directory]::CreateDirectory($directory)
    $staged = [IO.Path]::Combine($directory, [IO.Path]::GetRandomFileName())
    try {
        [IO.File]::WriteAllBytes($staged, $Bytes)
        if ($PreviousHash) {
            if ((Get-ReleaseHash $Path) -ne $PreviousHash) { throw "설치 중 파일이 변경됐어: $Path" }
            [IO.File]::Replace($staged, $Path, [System.Management.Automation.Language.NullString]::Value)
        } else { [IO.File]::Move($staged, $Path) }
    } finally {
        if ([IO.File]::Exists($staged)) { [IO.File]::Delete($staged) }
    }
}

try {
    if ([string]::IsNullOrWhiteSpace($ProjectPath)) {
        $ProjectPath = (Read-Host '빈 작업 폴더 또는 Unity 프로젝트 폴더 경로를 입력해 줘').Trim().Trim('"')
    }
    if (-not $ProjectPath) { throw '작업 폴더를 지정해 줘.' }
    $root = (Get-Item -LiteralPath $ProjectPath).FullName
    if ($root.Length -gt [IO.Path]::GetPathRoot($root).Length) {
        $root = $root.TrimEnd('\', '/')
    }
    if (![IO.Directory]::Exists($root) -or $root -eq [IO.Path]::GetPathRoot($root) -or $root -eq $PSScriptRoot) {
        throw '드라이브 루트와 배포 폴더를 제외한 작업 폴더를 선택해 줘.'
    }
    $unity = Find-UnityRoot $root
    $legacy = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'PreviousRelease.json') -Encoding UTF8 -Raw | ConvertFrom-Json
    $hasGit = $false
    if (Get-Command git -CommandType Application -ErrorAction SilentlyContinue) {
        $hasGit = & {
            $ErrorActionPreference = 'Continue'
            $inTree = git -C $root rev-parse --is-inside-work-tree 2>$null
            return $LASTEXITCODE -eq 0 -and $inTree -eq 'true'
        }
    }
    if ($hasGit) {
        $prefix = git -C $root rev-parse --show-prefix
        if ($LASTEXITCODE -ne 0) { throw 'Git 저장소에서 프로젝트의 상대 경로를 확인할 수 없어.' }
        $exclude = git -C $root rev-parse --path-format=absolute --git-path info/exclude
        if ($LASTEXITCODE -ne 0) { throw 'Git 저장소의 제외 규칙 파일 위치를 찾을 수 없어.' }

        $tracked = git -C $root --literal-pathspecs ls-files -- WorkFlowTH/Local
        if ($LASTEXITCODE -ne 0) { throw 'Git에서 추적하는 파일 목록을 확인할 수 없어.' }
        if ($tracked) { throw 'Git이 WorkFlowTH/Local 안의 파일을 이미 추적하고 있어. 설치 전에 해당 파일을 확인해 줘.' }

        $inputRoot = ([string]$prefix).TrimEnd('/')
        if (-not $inputRoot) { $inputRoot = '.' }
        $hookPath = git -C $root rev-parse --path-format=absolute --git-path hooks/pre-commit
        if ($LASTEXITCODE -ne 0) { throw 'Git pre-commit 위치를 찾을 수 없어.' }
        $customHooks = git -C $root config --get core.hooksPath
        if ($LASTEXITCODE -gt 1) { throw 'Git Hook 설정을 읽을 수 없어.' }
        $oldHook = [IO.File]::Exists($hookPath) -and !$customHooks -and (Get-ReleaseHash $hookPath) -eq $legacy.dispatcher
        if (!$oldHook -and [IO.File]::Exists($hookPath) -and (Read-ComparableText $hookPath) -match 'WorkFlowTH/Hooks/check-input') {
            throw "기존 Git Hook에서 WorkFlowTH/Hooks/check-input 호출만 제거하고 재실행해 줘: $hookPath"
        }
    }
    $source = Join-Path $PSScriptRoot 'ProjectFiles'
    if (-not [IO.File]::Exists((Join-Path $source 'AGENTS.md'))) { throw '배포 폴더에서 ProjectFiles/AGENTS.md를 찾을 수 없어.' }
    # 게임 저장소에서 관리하는 문서는 처음 설치할 때만 만든다.
    $projectFiles = @('WorkFlowTH/Specs/Map.md', 'WorkFlowTH/Project/ProjectAgent.md', 'WorkFlowTH/Project/TODO.md')
    $pending = @()
    $obsolete = @()
    $conflicts = @()
    foreach ($file in Get-ChildItem -LiteralPath $source -File -Recurse -Force) {
        $relative = $file.FullName.Substring($source.Length + 1)
        if ($relative.Replace('\', '/').StartsWith('Assets/')) {
            # Unity를 나중에 만들면 에이전트가 이 로컬 사본으로 린터를 연결한다.
            if ($unity) { $target = Join-Path $unity $relative }
            else { $target = Join-Path $root "WorkFlowTH/Local/Unity/$($file.Name)" }
        } else {
            $target = Join-Path $root $relative
        }
        Assert-SafeTarget $root $target
        $previous = ''
        $merged = $null
        if ([IO.File]::Exists($target)) {
            if ($relative.Replace('\', '/') -cin $projectFiles) { continue }
            if ($file.Extension -in '.dll', '.exe', '.png') {
                $matchesSource = [Collections.StructuralComparisons]::StructuralEqualityComparer.Equals(
                    [IO.File]::ReadAllBytes($file.FullName), [IO.File]::ReadAllBytes($target))
            } else {
                $matchesSource = (Read-ComparableText $file.FullName) -ceq (Read-ComparableText $target)
            }
            if ($matchesSource) { continue }
            $known = $legacy.files.PSObject.Properties[$relative.Replace('\', '/')]
            $previous = Get-ReleaseHash $target
            if ($relative.Replace('\', '/') -ceq '.codex/hooks.json') {
                $merged = Merge-ProjectHooks $target $file.FullName
                if ($null -eq $merged) { continue }
            } elseif (!$known -or $known.Value -notcontains $previous) { $conflicts += $relative; continue }
        } elseif ([IO.Directory]::Exists($target)) {
            $conflicts += $relative
            continue
        }
        $pending += [pscustomobject]@{ Source = $file.FullName; Target = $target; Name = $target.Substring($root.Length + 1); Previous = $previous; Merged = $merged }
    }
    foreach ($known in $legacy.files.PSObject.Properties) {
        if ($known.Name -cin $projectFiles) { continue }
        if (Test-Path -LiteralPath (Join-Path $source $known.Name)) { continue }
        $target = Join-Path $root $known.Name
        Assert-SafeTarget $root $target
        if ([IO.Directory]::Exists($target)) { $conflicts += $known.Name; continue }
        if (![IO.File]::Exists($target)) { continue }
        $hash = Get-ReleaseHash $target
        if ($known.Value -contains $hash) { $obsolete += [pscustomobject]@{ Path = $target; Hash = $hash } }
        else { $conflicts += $known.Name }
    }
    if ($conflicts.Count) {
        throw ("기존 공유 파일이 배포본과 충돌해. 아래 경로를 확인한 뒤 다시 실행해 줘." + [Environment]::NewLine + ($conflicts -join [Environment]::NewLine))
    }

    $localAgent = Join-Path $root 'WorkFlowTH/Local/LocalAgent.md'
    $localFolders = @('Temp', 'References/Style', 'References/Characters') | ForEach-Object {
        Join-Path $root "WorkFlowTH/Local/$_"
    }
    Assert-SafeTarget $root $localAgent
    if ([IO.Directory]::Exists($localAgent)) { throw 'LocalAgent.md는 파일이어야 해.' }
    foreach ($folder in $localFolders) {
        Assert-SafeTarget $root $folder
        if ([IO.File]::Exists($folder)) { throw "이 위치에 폴더가 필요해: $folder" }
    }

    if ($hasGit) {
        # 프로젝트가 하위 폴더에 있어도 info/exclude 규칙은 Git 저장소 루트를 기준으로 작성한다.
        $pattern = '/' + ([string]$prefix).Replace('[', '\[').Replace('*', '\*').Replace('?', '\?') + 'WorkFlowTH/Local/'
        Add-ExcludeRule $exclude $pattern
        git -C $root check-ignore -q -- WorkFlowTH/Local/
        if ($LASTEXITCODE -ne 0) { throw '다른 Git 규칙 때문에 개인 폴더가 제외되지 않았어. 제외 규칙을 확인해 줘.' }
    }
    Write-Host "설치 대상: $root"
    if ($unity) { Write-Host "Unity 프로젝트: $unity" }
    else { Write-Host '기획·아트·TODO를 먼저 설치해. Unity 연결은 첫 Unity 작업까지 보류해.' }
    if (!$hasGit) { Write-Host 'Git 저장소 감지 안 됨. 나중에 Git을 초기화해도 WorkFlowTH/Local/은 제외돼.' }
    foreach ($entry in $pending) {
        $bytes = $entry.Merged
        if ($null -eq $bytes) { $bytes = [IO.File]::ReadAllBytes($entry.Source) }
        Publish-File $entry.Target $bytes $entry.Previous
        Write-Host "설치한 파일: $($entry.Name)"
    }
    if ($hasGit) {
        $registered = @(git -C $root config --local --get-all workflowth.inputRoot)
        if ($LASTEXITCODE -gt 1) { throw '이전 입력 Hook 설정을 읽을 수 없어.' }
        if ($registered -ccontains $inputRoot) {
            git -C $root config --local --fixed-value --unset-all workflowth.inputRoot $inputRoot
            if ($LASTEXITCODE -ne 0) { throw '이전 입력 Hook 등록을 정리할 수 없어.' }
        }
        if ($oldHook -and !@($registered | Where-Object { $_ -cne $inputRoot }).Count -and (Get-ReleaseHash $hookPath) -eq $legacy.dispatcher) {
            [IO.File]::Delete($hookPath)
        }
    }
    foreach ($entry in $obsolete) {
        if ((Get-ReleaseHash $entry.Path) -ne $entry.Hash) { throw "설치 중 파일이 변경됐어: $($entry.Path)" }
        [IO.File]::Delete($entry.Path)
    }
    foreach ($folder in $localFolders) { [void][IO.Directory]::CreateDirectory($folder) }
    if (-not [IO.File]::Exists($localAgent)) {
        Publish-File $localAgent ($utf8.GetBytes("# 개인 지침`n`n이 게임 프로젝트에서 계속 적용할 개인 지침을 기록한다.`n"))
        Write-Host '개인 지침 파일을 만들었어. 경로: WorkFlowTH/Local/LocalAgent.md'
    }
    try { Install-PixelSnapper $root }
    catch { Write-Warning "Pixel Snapper 설치 건너뜀. $($_.Exception.Message)" }
    if ($env:WORKFLOWTH_SKIP_MCP -ne '1') {
        try { & (Join-Path $PSScriptRoot 'Tools/Aseprite/Register.ps1') }
        catch { Write-Warning "Aseprite MCP 건너뜀. $($_.Exception.Message)" }
    }
    Write-Host "설치 완료. 공유 파일 $($pending.Count)개를 반영했어. Codex의 /hooks 또는 설정 > Hooks에서 .env 보호 Hook을 검토하고 신뢰해 줘."
    exit 0
} catch {
    [Console]::Error.WriteLine("WorkFlowTH 설치 실패. " + $_.Exception.Message)
    exit 1
}
