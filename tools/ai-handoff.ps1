[CmdletBinding()]
param(
    [ValidateSet('New', 'Inspect')]
    [string]$Mode = 'Inspect',
    [string]$Ref = 'HEAD',
    [string]$Objective,
    [string]$Completed,
    [string]$Remaining,
    [string]$Tests,
    [string]$Blockers,
    [string]$Next
)

$ErrorActionPreference = 'Stop'
$repository = Split-Path -Parent $PSScriptRoot
$note = 'docs/AI_HANDOFF.md'

function Invoke-Git([string[]]$GitArguments) {
    $result = & git -C $repository @GitArguments
    if ($LASTEXITCODE -ne 0) {
        throw "Git failed: $($GitArguments -join ' ')"
    }
    $result
}

$commit = Invoke-Git @('rev-parse', '--verify', '--end-of-options', "$Ref^{commit}")
if ($Mode -eq 'Inspect') {
    Write-Output "Reviewing handoff at $commit"
    Invoke-Git @('show', "${commit}:$note")
    return
}

if ($Ref -ne 'HEAD') {
    throw 'New describes the current feature branch. Use Inspect to read another ref.'
}
$branch = Invoke-Git @('symbolic-ref', '--quiet', '--short', 'HEAD')
if ($branch -eq 'main') {
    throw 'Create handoffs from a feature branch.'
}
if (Invoke-Git @('status', '--porcelain')) {
    throw 'Commit or move outstanding work before generating a handoff.'
}
foreach ($field in @($Objective, $Completed, $Remaining, $Tests, $Blockers, $Next)) {
    if ([string]::IsNullOrWhiteSpace($field) -or $field -match '[\r\n]') {
        throw 'Provide one line each for Objective, Completed, Remaining, Tests, Blockers, and Next.'
    }
}

$date = Get-Date -Format 'yyyy-MM-dd'
@(
    '---'
    'title: AI development handoff'
    'status: implemented'
    "last_verified: $date"
    'source: active Git checkpoint'
    '---'
    ''
    '# AI handoff'
    ''
    "- Objective - $Objective"
    ('- Branch / code checkpoint - `{0}` at `{1}`.' -f $branch, $commit)
    "- Completed - $Completed"
    "- Remaining - $Remaining"
    "- Last tests - $Tests"
    "- Blockers - $Blockers"
    "- Next - $Next"
)
