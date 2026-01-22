#
# Phase Progress Auto-Update Hook (PowerShell)
# Automatically updates PROGRESS.md when TASKS.md is modified
#
# Events: PostToolUse (Edit, Write on TASKS.md files)
#

param(
    [string]$ToolName = $args[0],
    [string]$ToolInput = $args[1],
    [string]$ToolOutput = $args[2]
)

# Error handling
$ErrorActionPreference = "Continue"

# Configuration
try {
    $ProjectRoot = git rev-parse --show-toplevel 2>$null
    if (-not $ProjectRoot) { $ProjectRoot = "." }
} catch {
    $ProjectRoot = "."
}

$PhasesDir = Join-Path $ProjectRoot "docs/phases"
$ProgressFile = Join-Path $ProjectRoot "docs/PROGRESS.md"
$LogDir = Join-Path $ProjectRoot ".claude/logs"

function Write-Log {
    param([string]$Message)
    Write-Host "[Phase] " -ForegroundColor Blue -NoNewline
    Write-Host $Message -ForegroundColor White
}

function Write-SuccessLog {
    param([string]$Message)
    Write-Host "[Phase] " -ForegroundColor Green -NoNewline
    Write-Host "OK $Message" -ForegroundColor White
}

function Write-WarningLog {
    param([string]$Message)
    Write-Host "[Phase] " -ForegroundColor Yellow -NoNewline
    Write-Host "WARNING $Message" -ForegroundColor White

    # Log to error file if available
    if (Test-Path $LogDir) {
        $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
        Add-Content -Path (Join-Path $LogDir "error.log") -Value "[$timestamp] phase-progress.ps1: $Message"
    }
}

function Get-PhaseProgress {
    param([string]$TasksFile)

    if (-not (Test-Path $TasksFile)) {
        return 0
    }

    $content = Get-Content $TasksFile -Raw
    $total = ([regex]::Matches($content, "^- \[", [System.Text.RegularExpressions.RegexOptions]::Multiline)).Count
    $completed = ([regex]::Matches($content, "^- \[[xX]\]|`u{2705}", [System.Text.RegularExpressions.RegexOptions]::Multiline)).Count

    if ($total -eq 0) { return 0 }
    return [math]::Floor(($completed * 100) / $total)
}

function Get-ProgressBar {
    param([int]$Percent)

    $filled = [math]::Floor($Percent / 5)
    $empty = 20 - $filled

    $bar = ("█" * $filled) + ("░" * $empty)
    return "[$bar] $Percent%"
}

function Get-PhaseStatus {
    param([int]$Percent)

    if ($Percent -eq 100) { return "OK" }
    elseif ($Percent -gt 0) { return "IN_PROGRESS" }
    else { return "PENDING" }
}

function Update-ProgressFile {
    if (-not (Test-Path $PhasesDir)) {
        return
    }

    $totalPhases = 0
    $completedPhases = 0
    $totalProgress = 0

    $phaseDirs = Get-ChildItem -Path $PhasesDir -Directory -Filter "phase-*" -ErrorAction SilentlyContinue

    foreach ($phaseDir in $phaseDirs) {
        $tasksFile = Join-Path $phaseDir.FullName "TASKS.md"
        $progress = Get-PhaseProgress -TasksFile $tasksFile
        $totalProgress += $progress
        $totalPhases++

        if ($progress -eq 100) {
            $completedPhases++
        }
    }

    if ($totalPhases -gt 0) {
        $overall = [math]::Floor($totalProgress / $totalPhases)
        Write-SuccessLog "Overall Progress: $overall% ($completedPhases/$totalPhases phases complete)"
    }
}

function Test-TasksModification {
    return ($ToolInput -match "TASKS\.md" -or $ToolInput -match "phases/phase-")
}

# Main logic
if ($ToolName -eq "Edit" -or $ToolName -eq "Write") {
    if (Test-TasksModification) {
        Write-Log "TASKS.md modification detected, updating progress..."
        Update-ProgressFile
    }
}

exit 0
