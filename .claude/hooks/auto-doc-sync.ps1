#
# Auto Documentation Sync Hook (PowerShell)
# Automatically updates documentation after code changes
#
# Events: PostToolUse (Write, Edit, Bash with git commit)
#

param(
    [string]$ToolName = $args[0],
    [string]$ToolInput = $args[1],
    [string]$ToolOutput = $args[2],
    [string]$ExitCode = $args[3]
)

$ErrorActionPreference = "Stop"

# Configuration
try {
    $ProjectRoot = git rev-parse --show-toplevel 2>$null
    if (-not $ProjectRoot) { $ProjectRoot = "." }
} catch {
    $ProjectRoot = "."
}

$ChangelogFile = Join-Path $ProjectRoot "CHANGELOG.md"
$ReadmeFile = Join-Path $ProjectRoot "README.md"
$ClaudeDir = Join-Path $ProjectRoot ".claude"

function Write-InfoLog {
    param([string]$Message)
    Write-Host "[AUTO-SYNC] " -ForegroundColor Blue -NoNewline
    Write-Host "INFO $Message" -ForegroundColor White
}

function Write-SuccessLog {
    param([string]$Message)
    Write-Host "[AUTO-SYNC] " -ForegroundColor Green -NoNewline
    Write-Host "OK $Message" -ForegroundColor White
}

function Write-WarningLog {
    param([string]$Message)
    Write-Host "[AUTO-SYNC] " -ForegroundColor Yellow -NoNewline
    Write-Host "WARNING $Message" -ForegroundColor White
}

function Update-Changelog {
    param([string]$CommitMsg)

    $commitType = "chore"
    $commitScope = ""
    $commitDesc = $CommitMsg

    # Parse conventional commit: type(scope): description
    if ($CommitMsg -match '^([a-z]+)\(([^)]+)\):\s*(.+)$') {
        $commitType = $Matches[1]
        $commitScope = $Matches[2]
        $commitDesc = $Matches[3]
    }
    # Parse: type: description
    elseif ($CommitMsg -match '^([a-z]+):\s*(.+)$') {
        $commitType = $Matches[1]
        $commitDesc = $Matches[2]
    }

    $today = Get-Date -Format "yyyy-MM-dd"

    $entry = switch ($commitType) {
        "feat"     { "- **Added**: $commitDesc" }
        "fix"      { "- **Fixed**: $commitDesc" }
        "docs"     { "- **Docs**: $commitDesc" }
        "refactor" { "- **Changed**: $commitDesc" }
        "test"     { "- **Test**: $commitDesc" }
        default    { "- $commitDesc" }
    }

    if ($commitScope) {
        $entry = "$entry (``$commitScope``)"
    }

    # Create CHANGELOG if not exists
    if (-not (Test-Path $ChangelogFile)) {
        $changelogTemplate = @"
# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

"@
        Set-Content -Path $ChangelogFile -Value $changelogTemplate -NoNewline
        Write-InfoLog "Created CHANGELOG.md"
    }

    # Add entry under [Unreleased]
    $content = Get-Content $ChangelogFile -Raw
    if ($content -match '## \[Unreleased\]') {
        $content = $content -replace '(## \[Unreleased\]\r?\n)', "`$1$entry`n"
        Set-Content -Path $ChangelogFile -Value $content -NoNewline
        Write-SuccessLog "Added to CHANGELOG: $entry"
    }
}

function Update-ReadmeStats {
    if (-not (Test-Path $ReadmeFile)) { return }

    $agentsCount = (Get-ChildItem -Path (Join-Path $ClaudeDir "agents") -Filter "*.md" -ErrorAction SilentlyContinue).Count
    $skillsCount = (Get-ChildItem -Path (Join-Path $ClaudeDir "skills") -Filter "*.md" -Recurse -ErrorAction SilentlyContinue).Count
    $hooksCount = (Get-ChildItem -Path (Join-Path $ClaudeDir "hooks") -Include "*.md","*.ps1" -ErrorAction SilentlyContinue).Count
    $commandsCount = (Get-ChildItem -Path (Join-Path $ClaudeDir "commands") -Filter "*.md" -ErrorAction SilentlyContinue).Count

    $content = Get-Content $ReadmeFile -Raw
    if ($content -match '## Stats') {
        Write-InfoLog "README stats: Agents=$agentsCount, Skills=$skillsCount, Hooks=$hooksCount, Commands=$commandsCount"
    }
}

# Main logic

# Handle git commit events
if ($ToolName -eq "Bash" -and $ToolInput -match "git commit") {
    # Check if commit was successful (look for commit hash pattern)
    if ($ToolOutput -match '\[[^\]]+\s+[a-f0-9]{7,}\]') {
        Write-InfoLog "Git commit detected, syncing documentation..."

        try {
            $CommitMsg = git log -1 --pretty=%B 2>$null | Select-Object -First 1

            if ($CommitMsg) {
                Update-Changelog -CommitMsg $CommitMsg
            }
        } catch {
            Write-WarningLog "Could not get commit message: $_"
        }

        Update-ReadmeStats
        Write-SuccessLog "Documentation sync complete"
    }
}

# Handle file creation/modification in .claude directory
if ($ToolName -eq "Write" -or $ToolName -eq "Edit") {
    if ($ToolInput -match "\.claude[/\\]") {
        Write-InfoLog "Claude config changed, consider running: /readme-sync"
        Update-ReadmeStats
    }
}

exit 0
