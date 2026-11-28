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
    # Check each existing component, including junctions and broken links.
    $itemPath = $Path
    while ($itemPath -ne $Root) {
        $item = Get-Item -LiteralPath $itemPath -Force -ErrorAction SilentlyContinue
        if ($item) {
            if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) {
                throw "Linked destination requires review: $itemPath"
            }
            if ($itemPath -ne $Path -and -not $item.PSIsContainer) {
                throw "Expected a directory at $itemPath"
            }
        }
        $itemPath = [IO.Path]::GetDirectoryName($itemPath)
        if (-not $itemPath) { throw "Path outside project: $Path" }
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
        $ProjectPath = (Read-Host 'Unity project folder (paste its path)').Trim().Trim('"')
    }
    if (-not $ProjectPath) { throw 'A Unity project folder is required.' }
    $root = (Get-Item -LiteralPath $ProjectPath).FullName
    if ($root.Length -gt [IO.Path]::GetPathRoot($root).Length) {
        $root = $root.TrimEnd('\', '/')
    }
    foreach ($folder in 'Assets', 'Packages') {
        if (-not [IO.Directory]::Exists((Join-Path $root $folder))) {
            throw "Select the Unity project root. Missing directory: $folder"
        }
    }
    if (-not [IO.File]::Exists((Join-Path $root 'ProjectSettings/ProjectVersion.txt'))) {
        throw 'Missing ProjectSettings/ProjectVersion.txt.'
    }
    $inTree = git -C $root rev-parse --is-inside-work-tree
    if ($LASTEXITCODE -ne 0 -or $inTree -ne 'true') { throw 'The Unity project must be in a Git working tree.' }
    $prefix = git -C $root rev-parse --show-prefix
    if ($LASTEXITCODE -ne 0) { throw 'Could not locate the project within the repository.' }
    $exclude = git -C $root rev-parse --path-format=absolute --git-path info/exclude
    if ($LASTEXITCODE -ne 0) { throw 'Could not locate the repository exclude file.' }

    $tracked = git -C $root --literal-pathspecs ls-files -- WorkFlowTH/Local
    if ($LASTEXITCODE -ne 0) { throw 'Could not verify the Git index.' }
    if ($tracked) { throw 'WorkFlowTH/Local already contains tracked files. Review them before installation.' }

    $source = Join-Path $PSScriptRoot 'ProjectFiles'
    if (-not [IO.File]::Exists((Join-Path $source 'AGENTS.md'))) { throw 'Missing ProjectFiles distribution.' }
    $pending = @()
    $conflicts = @()
    foreach ($file in Get-ChildItem -LiteralPath $source -File -Recurse -Force) {
        $relative = $file.FullName.Substring($source.Length + 1)
        $target = Join-Path $root $relative
        Assert-SafeTarget $root $target
        if ([IO.File]::Exists($target)) {
            if ((Read-ComparableText $file.FullName) -cne (Read-ComparableText $target)) {
                $conflicts += $relative
            }
        } elseif ([IO.Directory]::Exists($target)) {
            $conflicts += $relative
        } else {
            $pending += [pscustomobject]@{ Source = $file.FullName; Target = $target; Name = $relative }
        }
    }
    if ($conflicts.Count) {
        throw ("Shared file conflicts. Review before reinstalling:" + [Environment]::NewLine + ($conflicts -join [Environment]::NewLine))
    }

    $localAgent = Join-Path $root 'WorkFlowTH/Local/LocalAgent.md'
    $localTemp = Join-Path $root 'WorkFlowTH/Local/Temp'
    Assert-SafeTarget $root $localAgent
    Assert-SafeTarget $root $localTemp
    if ([IO.Directory]::Exists($localAgent) -or [IO.File]::Exists($localTemp)) {
        throw 'Expected a LocalAgent.md file and a Local/Temp directory.'
    }

    # info/exclude patterns are relative to the Git root, including in monorepos.
    $pattern = '/' + ([string]$prefix).Replace('[', '\[').Replace('*', '\*').Replace('?', '\?') + 'WorkFlowTH/Local/'
    Add-ExcludeRule $exclude $pattern
    git -C $root check-ignore -q -- WorkFlowTH/Local/
    if ($LASTEXITCODE -ne 0) { throw 'A Git ignore override prevents the private exclusion. Review the Git rules.' }

    Write-Host "Project: $root"
    foreach ($entry in $pending) {
        Publish-File $entry.Target ([IO.File]::ReadAllBytes($entry.Source))
        Write-Host "Installed $($entry.Name)"
    }
    [void][IO.Directory]::CreateDirectory($localTemp)
    if (-not [IO.File]::Exists($localAgent)) {
        Publish-File $localAgent ($utf8.GetBytes("# Local Agent`n`nPersonal instructions for this game project.`n"))
        Write-Host 'Created WorkFlowTH/Local/LocalAgent.md'
    }
    Write-Host "Ready. Installed $($pending.Count) shared file(s). Existing personal files were preserved."
    exit 0
} catch {
    [Console]::Error.WriteLine("WorkFlowTH setup failed. " + $_.Exception.Message)
    exit 1
}
