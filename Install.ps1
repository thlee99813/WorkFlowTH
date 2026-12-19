[CmdletBinding()]
param([string]$ProjectPath = $env:WORKFLOWTH_TARGET, [string]$ConfirmedPath)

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
            throw "기존 파일과 내용 불일치. 원본 유지 : $target"
        }
        Publish-File $target ([IO.File]::ReadAllBytes($sourcePath)) ''
    }
    Write-Host 'Pixel Snapper 1.0.0 준비 완료 (Windows x64).'
}

function Merge-ProjectHooks([string]$Existing, [string]$Incoming) {
    $config = Read-ComparableText $Existing | ConvertFrom-Json
    $group = (Read-ComparableText $Incoming | ConvertFrom-Json).hooks.PreToolUse[0]
    if (!$config -or !$config.PSObject.Properties['hooks'] -or $config.hooks -isnot [pscustomobject]) {
        throw "Codex Hook 설정 오류. hooks 객체 확인 필요 : $Existing"
    }
    $events = $config.hooks.PSObject.Properties['PreToolUse']
    if (!$events) {
        $config.hooks | Add-Member -NotePropertyName PreToolUse -NotePropertyValue @($group)
    } else {
        if ($events.Value -isnot [array]) { throw "Codex Hook 설정 오류. PreToolUse 배열 확인 필요 : $Existing" }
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
            if ((Get-ReleaseHash $Path) -ne $PreviousHash) { throw "설치 중 파일 변경 감지 : $Path" }
            [IO.File]::Replace($staged, $Path, [System.Management.Automation.Language.NullString]::Value)
        } else { [IO.File]::Move($staged, $Path) }
    } finally {
        if ([IO.File]::Exists($staged)) { [IO.File]::Delete($staged) }
    }
}

try {
    if ([string]::IsNullOrWhiteSpace($ProjectPath)) {
        $ProjectPath = ([string](Read-Host '작업 폴더 또는 Unity 프로젝트 폴더 경로 입력 ')).Trim().Trim('"')
    }
    if (!$ProjectPath) { Write-Host '설치 취소'; exit 0 }
    $root = (Get-Item -LiteralPath $ProjectPath).FullName
    if ($root.Length -gt [IO.Path]::GetPathRoot($root).Length) {
        $root = $root.TrimEnd('\', '/')
    }
    if (![IO.Directory]::Exists($root) -or $root -eq [IO.Path]::GetPathRoot($root) -or $root -eq $PSScriptRoot) {
        throw '설치 대상 오류. 드라이브 루트 및 배포 폴더 선택 불가.'
    }
    # 직접 실행하거나 이전 버전의 배치 파일에서 호출한 경우에도 쓰기 전에 확인한다.
    if ($ConfirmedPath -ne $root) {
        Write-Host "설치 대상 : $root"
        if (([string](Read-Host '설치 진행 [Y] / 취소 [N, Enter] ')).Trim() -ne 'Y') {
            Write-Host '설치 취소'
            exit 0
        }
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
        if ($LASTEXITCODE -ne 0) { throw 'Git 프로젝트 상대 경로 확인 실패.' }
        $exclude = git -C $root rev-parse --path-format=absolute --git-path info/exclude
        if ($LASTEXITCODE -ne 0) { throw 'Git 제외 규칙 파일 경로 확인 실패.' }

        $tracked = git -C $root --literal-pathspecs ls-files -- WorkFlowTH/Local
        if ($LASTEXITCODE -ne 0) { throw 'Git 추적 파일 목록 조회 실패.' }
        if ($tracked) { throw 'WorkFlowTH/Local 내 Git 추적 파일 발견. 개인 파일 확인 필요.' }

        $inputRoot = ([string]$prefix).TrimEnd('/')
        if (-not $inputRoot) { $inputRoot = '.' }
        $hookPath = git -C $root rev-parse --path-format=absolute --git-path hooks/pre-commit
        if ($LASTEXITCODE -ne 0) { throw 'Git pre-commit 경로 확인 실패.' }
        $customHooks = git -C $root config --get core.hooksPath
        if ($LASTEXITCODE -gt 1) { throw 'Git Hook 설정 조회 실패.' }
        $oldHook = [IO.File]::Exists($hookPath) -and !$customHooks -and (Get-ReleaseHash $hookPath) -eq $legacy.dispatcher
        if (!$oldHook -and [IO.File]::Exists($hookPath) -and (Read-ComparableText $hookPath) -match 'WorkFlowTH/Hooks/check-input') {
            throw "기존 Git Hook에서 WorkFlowTH/Hooks/check-input 호출 제거 후 재실행 필요 : $hookPath"
        }
    }
    $source = Join-Path $PSScriptRoot 'ProjectFiles'
    if (-not [IO.File]::Exists((Join-Path $source 'AGENTS.md'))) { throw '배포 파일 누락. ProjectFiles/AGENTS.md' }
    # 게임 저장소에서 관리하는 문서는 처음 설치할 때만 만든다.
    $projectFiles = @('WorkFlowTH/Specs/Map.md', 'WorkFlowTH/Project/ProjectAgent.md', 'WorkFlowTH/Project/TODO.md')
    $pending = @()
    $obsolete = @()
    $conflicts = @()
    # 팀에서 수정한 공유 파일은 그대로 두고 나머지만 갱신한다.
    $kept = @()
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
            } elseif (!$known -or $known.Value -notcontains $previous) { $kept += $relative; continue }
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
        else { $kept += $known.Name }
    }
    if ($conflicts.Count) {
        throw ("파일 경로에 폴더 존재. 다음 경로 확인 후 재실행 필요." + [Environment]::NewLine + ($conflicts -join [Environment]::NewLine))
    }

    $localAgent = Join-Path $root 'WorkFlowTH/Local/LocalAgent.md'
    $localFolders = @('Temp', 'References/Style', 'References/Characters') | ForEach-Object {
        Join-Path $root "WorkFlowTH/Local/$_"
    }
    Assert-SafeTarget $root $localAgent
    if ([IO.Directory]::Exists($localAgent)) { throw 'LocalAgent.md 경로에 폴더 존재. 파일 경로 확인 필요.' }
    foreach ($folder in $localFolders) {
        Assert-SafeTarget $root $folder
        if ([IO.File]::Exists($folder)) { throw "폴더 경로에 파일 존재 : $folder" }
    }

    if ($hasGit) {
        # 프로젝트가 하위 폴더에 있어도 info/exclude 규칙은 Git 저장소 루트를 기준으로 작성한다.
        $pattern = '/' + ([string]$prefix).Replace('[', '\[').Replace('*', '\*').Replace('?', '\?') + 'WorkFlowTH/Local/'
        Add-ExcludeRule $exclude $pattern
        git -C $root check-ignore -q -- WorkFlowTH/Local/
        if ($LASTEXITCODE -ne 0) { throw '개인 폴더 Git 제외 실패. 기존 제외 규칙 확인 필요.' }
    }
    if ($unity) { Write-Host "Unity 프로젝트 : $unity" }
    else { Write-Host 'Unity 프로젝트 : 감지되지 않음. 린터 연결 보류.' }
    if (!$hasGit) { Write-Host 'Git 저장소 : 감지되지 않음. 개인 폴더 제외 규칙 유지.' }
    foreach ($entry in $pending) {
        $bytes = $entry.Merged
        if ($null -eq $bytes) { $bytes = [IO.File]::ReadAllBytes($entry.Source) }
        Publish-File $entry.Target $bytes $entry.Previous
        Write-Verbose "반영 파일 : $($entry.Name)"
    }
    if ($hasGit) {
        $registered = @(git -C $root config --local --get-all workflowth.inputRoot)
        if ($LASTEXITCODE -gt 1) { throw '이전 입력 Hook 설정 조회 실패.' }
        if ($registered -ccontains $inputRoot) {
            git -C $root config --local --fixed-value --unset-all workflowth.inputRoot $inputRoot
            if ($LASTEXITCODE -ne 0) { throw '이전 입력 Hook 등록 해제 실패.' }
        }
        if ($oldHook -and !@($registered | Where-Object { $_ -cne $inputRoot }).Count -and (Get-ReleaseHash $hookPath) -eq $legacy.dispatcher) {
            [IO.File]::Delete($hookPath)
        }
    }
    foreach ($entry in $obsolete) {
        if ((Get-ReleaseHash $entry.Path) -ne $entry.Hash) { throw "설치 중 파일 변경 감지 : $($entry.Path)" }
        [IO.File]::Delete($entry.Path)
    }
    foreach ($folder in $localFolders) { [void][IO.Directory]::CreateDirectory($folder) }
    if (-not [IO.File]::Exists($localAgent)) {
        Publish-File $localAgent ($utf8.GetBytes("# 개인 지침`n`n이 게임 프로젝트에서 계속 적용할 개인 지침을 기록한다.`n"))
        Write-Host '개인 지침 생성 : WorkFlowTH/Local/LocalAgent.md'
    }
    try { Install-PixelSnapper $root }
    catch { Write-Warning "Pixel Snapper 설치 보류. $($_.Exception.Message)" }
    if ($env:WORKFLOWTH_SKIP_MCP -ne '1') {
        try { & (Join-Path $PSScriptRoot 'Tools/Aseprite/Register.ps1') }
        catch { Write-Warning "Aseprite MCP 등록 보류. $($_.Exception.Message)" }
    }
    if ($pending | Where-Object { $_.Name.Replace('\', '/') -eq '.codex/hooks.json' }) {
        Write-Host 'Codex .env 보호 Hook : 등록 완료. 최초 사용 전 설정 > Hooks 또는 /hooks에서 검토 및 신뢰 필요.'
    }
    if ($kept.Count) {
        Write-Warning ("팀에서 수정한 파일 $($kept.Count)개는 건너뜀. 배포본의 새 내용이 필요하면 직접 반영." + [Environment]::NewLine + ($kept -join [Environment]::NewLine))
    }
    if ($pending.Count -or $obsolete.Count) {
        Write-Host "반영 완료. 설치·갱신 $($pending.Count)개, 정리 $($obsolete.Count)개."
    } else { Write-Host '반영 완료. 배포 파일 변경 없음.' }
    exit 0
} catch {
    [Console]::Error.WriteLine("WorkFlowTH 설치 실패. " + $_.Exception.Message)
    exit 1
}
