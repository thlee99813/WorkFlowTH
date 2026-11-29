$ErrorActionPreference = 'Stop'

function Deny-Edit([string]$Reason = 'WorkFlowTH: .env 파일은 사용자가 직접 수정합니다. 공유 예시는 .env.example에 작성하세요.') {
    [Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)
    [Console]::WriteLine((@{ hookSpecificOutput = @{
        hookEventName = 'PreToolUse'; permissionDecision = 'deny'; permissionDecisionReason = $Reason
    } } | ConvertTo-Json -Compress))
    exit 0
}

try {
    $eventData = [Console]::In.ReadToEnd() | ConvertFrom-Json
    $command = $eventData.tool_input.command
    if ($command -isnot [string]) { Deny-Edit }
    if ($eventData.tool_name -eq 'apply_patch') {
        foreach ($line in ($command -split '\r?\n')) {
            if ($line -notmatch '^\*\*\* (?:Add File|Update File|Delete File|Move to): (.+)$') { continue }
            $path = $Matches[1].Trim().Trim('"')
            $name = [IO.Path]::GetFileName($path.Replace('/', '\')).TrimEnd(' ', '.')
            $name = ($name -split ':', 2)[0]
            if ($name -match '^\.env(?:\..*)?$' -and $name -ine '.env.example') { Deny-Edit }
        }
    } elseif ($eventData.tool_name -eq 'Bash') {
        # Shell 입력은 경로 목록이 아니므로 리터럴 대상과 단순 읽기 명령만 판별한다.
        $envPath = '(?<![\w.-])\.env(?!\.example(?![\w.-]))(?=$|[^\w-])'
        if ($command -match $envPath) {
            $simpleRead = '^\s*(?:cat|type|Get-Content|Get-Item|Test-Path)\s+(?:-LiteralPath\s+)?(?:[\w./\\:-]+|"[\w ./\\:-]+"|''[\w ./\\:-]+'')\s*$'
            if ($command -notmatch $simpleRead) { Deny-Edit }
        }
    }
} catch {
    Deny-Edit 'WorkFlowTH: invalid pre-tool hook input'
}
