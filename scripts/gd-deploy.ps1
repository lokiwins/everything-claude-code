# Deploy this branch to %USERPROFILE%\.claude on Windows, honoring gd-keep.md.
# Items marked `- [ ]` in gd-keep.md stay in the repo but are removed from the target.
# Game-development branch deploy script (Windows only).
#
# Usage (PowerShell 7+ or Windows PowerShell 5.1):
#   pwsh -File scripts\gd-deploy.ps1            # deploy
#   pwsh -File scripts\gd-deploy.ps1 -DryRun    # show what would be removed

[CmdletBinding()]
param(
    [switch]$DryRun,
    [string]$Target = $(if ($env:CLAUDE_HOME) { $env:CLAUDE_HOME } else { Join-Path $env:USERPROFILE '.claude' })
)

$ErrorActionPreference = 'Stop'

$Repo = Split-Path -Parent $PSScriptRoot
$Keep = Join-Path $Repo 'gd-keep.md'
$BackupDir = Join-Path $env:USERPROFILE '.claude-backups'
$DeployDirs = @('agents', 'commands', 'skills', 'rules', 'scripts')  # hooks are not deployed: the user declined them

if (-not (Test-Path $Keep)) {
    throw "missing $Keep"
}

if (-not $DryRun) {
    New-Item -ItemType Directory -Force -Path $BackupDir, $Target | Out-Null
    $stamp = Get-Date -Format 'yyyy-MM-dd-HHmmss'
    $backup = Join-Path $BackupDir "pre-gd-deploy-$stamp.zip"
    $existing = $DeployDirs | ForEach-Object { Join-Path $Target $_ } | Where-Object { Test-Path $_ }
    if ($existing) {
        Compress-Archive -Path $existing -DestinationPath $backup -Force
        Write-Host "backup: $backup"
    }

    foreach ($d in $DeployDirs) {
        $src = Join-Path $Repo $d
        $dst = Join-Path $Target $d
        # robocopy copies without deleting extra files at the target, like rsync -a.
        # rules/README.md has no paths: frontmatter, so it would load every session.
        $exclude = if ($d -eq 'rules') { @('/XF', (Join-Path $src 'README.md')) } else { @() }
        robocopy $src $dst /E /NFL /NDL /NJH /NJS /NP @exclude | Out-Null
        if ($LASTEXITCODE -ge 8) {
            throw "robocopy failed for $d (exit $LASTEXITCODE)"
        }
    }
}

# Map each unticked line to its deployed path and remove it.
$pattern = '^- \[ \] `([^`]+)` \(([a-z]+)\)'
$removed = 0
foreach ($line in Get-Content $Keep) {
    if ($line -notmatch $pattern) { continue }
    $name = $Matches[1]
    $kind = $Matches[2]
    $path = switch ($kind) {
        'skill' { "skills/$name" }
        'cmd'   { "commands/$name.md" }
        'agent' { "agents/$name.md" }
        'rule'  { $name }
        default { Write-Warning "unknown kind '$kind' for $name"; $null }
    }
    if (-not $path) { continue }
    $full = Join-Path $Target $path
    if (Test-Path $full) {
        if ($DryRun) { Write-Host "would remove $path" } else { Remove-Item -Recurse -Force $full }
        $removed++
    }
}

Write-Host "removed $removed unticked item(s) from $Target"
