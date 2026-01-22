#
# Notification Handler Hook (PowerShell)
# Handles various notification events with appropriate responses
#
# Events: Notification
#

param(
    [string]$NotificationType = $args[0],
    [string]$NotificationMessage = $args[1]
)

function Write-Success {
    param([string]$Message)
    Write-Host "[Notify] " -ForegroundColor Green -NoNewline
    Write-Host "OK $Message" -ForegroundColor White
}

function Write-WarningMsg {
    param([string]$Message)
    Write-Host "[Notify] " -ForegroundColor Yellow -NoNewline
    Write-Host "WARNING $Message" -ForegroundColor White
}

function Write-ErrorMsg {
    param([string]$Message)
    Write-Host "[Notify] " -ForegroundColor Red -NoNewline
    Write-Host "ERROR $Message" -ForegroundColor White
}

function Write-InfoMsg {
    param([string]$Message)
    Write-Host "[Notify] " -ForegroundColor Blue -NoNewline
    Write-Host "INFO $Message" -ForegroundColor White
}

# Main logic
switch -Regex ($NotificationType) {
    "^(success|complete|done)$" {
        Write-Success $NotificationMessage
    }
    "^(warning|warn)$" {
        Write-WarningMsg $NotificationMessage
    }
    "^(error|fail|failed)$" {
        Write-ErrorMsg $NotificationMessage
    }
    "^(info|information)$" {
        Write-InfoMsg $NotificationMessage
    }
    "^phase_complete$" {
        Write-Success "Phase completed: $NotificationMessage"
        Write-InfoMsg "Consider starting the next phase"
    }
    "^task_complete$" {
        Write-Success "Task completed: $NotificationMessage"
    }
    "^build_success$" {
        Write-Success "Build successful"
    }
    "^build_failed$" {
        Write-ErrorMsg "Build failed: $NotificationMessage"
    }
    "^test_passed$" {
        Write-Success "All tests passed"
    }
    "^test_failed$" {
        Write-ErrorMsg "Tests failed: $NotificationMessage"
    }
    default {
        Write-InfoMsg "${NotificationType}: $NotificationMessage"
    }
}

exit 0
