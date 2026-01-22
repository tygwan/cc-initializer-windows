#
# Post-Tool-Use Tracker Hook (PowerShell)
# Tracks file changes and tool usage for session awareness
# Outputs structured JSONL metrics for analytics
#
# Events: PostToolUse (all tools)
#

param(
    [string]$ToolName = $args[0],
    [string]$ToolInput = $args[1],
    [string]$ToolOutput = $args[2],
    [string]$ExitCode = $args[3]
)

if (-not $ExitCode) { $ExitCode = "0" }

# Configuration
try {
    $ProjectRoot = git rev-parse --show-toplevel 2>$null
    if (-not $ProjectRoot) { $ProjectRoot = "." }
} catch {
    $ProjectRoot = "."
}

$SessionLog = Join-Path $ProjectRoot ".claude/session.log"
$ChangesLog = Join-Path $ProjectRoot ".claude/changes.log"
$MetricsFile = Join-Path $ProjectRoot ".claude/analytics/metrics.jsonl"
$RetentionDays = 30

# Ensure directories exist
$sessionDir = Split-Path $SessionLog -Parent
$metricsDir = Split-Path $MetricsFile -Parent
if (-not (Test-Path $sessionDir)) { New-Item -ItemType Directory -Path $sessionDir -Force | Out-Null }
if (-not (Test-Path $metricsDir)) { New-Item -ItemType Directory -Path $metricsDir -Force | Out-Null }

# Get timestamps
$Timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
$IsoTimestamp = (Get-Date).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ssZ")

# Determine success status
$Success = if ($ExitCode -eq "0") { "true" } else { "false" }

function Get-Filename {
    param([string]$Input)

    if ($Input -match 'file_path["\s:]+["'']?([^"''`,]+)') {
        return $Matches[1]
    }
    if ($Input -match '"path"["\s:]+["'']([^"'']+)') {
        return $Matches[1]
    }
    return ""
}

function Write-ToolUsage {
    param(
        [string]$Tool,
        [string]$Input
    )

    $filename = Get-Filename -Input $Input
    $displayText = if ($filename) { $filename } else { $Input.Substring(0, [Math]::Min(50, $Input.Length)) }

    # Log to session log
    Add-Content -Path $SessionLog -Value "[$Timestamp] $Tool`: $displayText"

    # Keep only last 100 lines
    if (Test-Path $SessionLog) {
        $lines = Get-Content $SessionLog -Tail 100
        Set-Content -Path $SessionLog -Value $lines
    }
}

function Write-Metrics {
    param(
        [string]$Tool,
        [string]$Input,
        [string]$Success
    )

    $filename = Get-Filename -Input $Input

    # Determine tool category
    $category = switch ($Tool) {
        { $_ -in @("Read", "Write", "Edit", "MultiEdit", "Glob", "Grep") } { "file" }
        { $_ -in @("Bash", "KillShell") } { "shell" }
        "Task" { "agent" }
        "Skill" { "skill" }
        { $_ -in @("WebFetch", "WebSearch") } { "web" }
        "TodoWrite" { "planning" }
        { $_ -in @("AskUserQuestion", "EnterPlanMode", "ExitPlanMode") } { "interaction" }
        default { "other" }
    }

    # Extract additional context
    $context = ""
    if ($Tool -eq "Task" -and $Input -match 'subagent_type["\s:]+["'']?([^"''`,]+)') {
        $context = $Matches[1]
    }
    elseif ($Tool -eq "Skill" -and $Input -match 'skill["\s:]+["'']?([^"''`,]+)') {
        $context = $Matches[1]
    }

    # Build JSON entry
    $jsonObj = @{
        ts = $IsoTimestamp
        type = "tool"
        name = $Tool
        category = $category
        success = ($Success -eq "true")
    }

    if ($filename) { $jsonObj.file = $filename }
    if ($context) { $jsonObj.context = $context }

    $jsonEntry = $jsonObj | ConvertTo-Json -Compress
    Add-Content -Path $MetricsFile -Value $jsonEntry

    # Rotate metrics if needed
    Invoke-MetricsRotation
}

function Write-FileChange {
    param(
        [string]$Tool,
        [string]$Input
    )

    switch ($Tool) {
        { $_ -in @("Write", "Edit", "MultiEdit") } {
            $filename = Get-Filename -Input $Input
            if ($filename) {
                Add-Content -Path $ChangesLog -Value "[$Timestamp] MODIFIED: $filename"
            }
        }
        "Bash" {
            if ($Input -match "git add|git commit") {
                $truncated = $Input.Substring(0, [Math]::Min(80, $Input.Length))
                Add-Content -Path $ChangesLog -Value "[$Timestamp] GIT: $truncated"
            }
        }
    }

    # Keep only last 50 entries
    if (Test-Path $ChangesLog) {
        $lines = Get-Content $ChangesLog -Tail 50
        Set-Content -Path $ChangesLog -Value $lines
    }
}

function Invoke-MetricsRotation {
    if (-not (Test-Path $MetricsFile)) { return }

    $fileSize = (Get-Item $MetricsFile).Length

    # Rotate if > 10MB
    if ($fileSize -gt 10MB) {
        $archiveFile = $MetricsFile -replace '\.jsonl$', "-$(Get-Date -Format 'yyyyMMdd').jsonl"
        Move-Item -Path $MetricsFile -Destination $archiveFile -Force

        # Remove old archives
        $metricsDir = Split-Path $MetricsFile -Parent
        Get-ChildItem -Path $metricsDir -Filter "metrics-*.jsonl" |
            Where-Object { $_.LastWriteTime -lt (Get-Date).AddDays(-$RetentionDays) } |
            Remove-Item -Force
    }
}

# Main logic
Write-ToolUsage -Tool $ToolName -Input $ToolInput
Write-Metrics -Tool $ToolName -Input $ToolInput -Success $Success
Write-FileChange -Tool $ToolName -Input $ToolInput

exit 0
