#
# Pre-Tool-Use Safety Hook (PowerShell)
# Blocks dangerous operations before execution
#
# Events: PreToolUse (Bash, Write, Edit)
#

param(
    [string]$ToolName = $args[0],
    [string]$ToolInput = $args[1]
)

# Dangerous bash/PowerShell commands
$DangerousBashPatterns = @(
    "rm -rf /",
    "rm -rf ~",
    "rm -rf \*",
    "Remove-Item .* -Recurse -Force",
    "rd /s /q C:\\",
    "> /dev/sda",
    "mkfs\.",
    "dd if=",
    ":(){:|:&};:",
    "chmod -R 777 /",
    "chown -R",
    "curl.*\| ?sh",
    "wget.*\| ?sh",
    "Invoke-Expression.*Download",
    "IEX.*Net.WebClient",
    "git push.*--force.*main",
    "git push.*--force.*master",
    "git reset --hard.*origin",
    "DROP DATABASE",
    "DROP TABLE",
    "TRUNCATE",
    "DELETE FROM.*WHERE 1",
    "Format-Volume"
)

# Protected file patterns
$ProtectedFiles = @(
    ".env",
    ".env.local",
    ".env.production",
    "credentials",
    "secrets",
    "private_key",
    "id_rsa",
    ".pem",
    "password"
)

function Write-Block {
    param([string]$Message)
    Write-Host "[Safety] " -ForegroundColor Red -NoNewline
    Write-Host "BLOCKED: $Message" -ForegroundColor White
}

function Write-Warning {
    param([string]$Message)
    Write-Host "[Safety] " -ForegroundColor Yellow -NoNewline
    Write-Host "WARNING: $Message" -ForegroundColor White
}

function Test-DangerousBash {
    param([string]$Input)

    foreach ($pattern in $DangerousBashPatterns) {
        if ($Input -match [regex]::Escape($pattern)) {
            Write-Block "Dangerous command detected: $pattern"
            exit 1
        }
    }
}

function Test-ProtectedFiles {
    param([string]$Input)

    foreach ($pattern in $ProtectedFiles) {
        if ($Input -match [regex]::Escape($pattern)) {
            Write-Warning "Accessing potentially sensitive file: $pattern"
            # Warning only, not blocking
        }
    }
}

function Test-GitSafety {
    param([string]$Input)

    # Block force push to main/master
    if ($Input -match "git push.*--force.*(main|master)") {
        Write-Block "Force push to main/master branch is not allowed"
        exit 1
    }

    # Warn on destructive operations
    if ($Input -match "git reset --hard|git clean -fd") {
        Write-Warning "Destructive git operation detected"
    }
}

# Main logic
switch ($ToolName) {
    "Bash" {
        Test-DangerousBash -Input $ToolInput
        Test-GitSafety -Input $ToolInput
    }
    { $_ -in @("Write", "Edit") } {
        Test-ProtectedFiles -Input $ToolInput
    }
}

exit 0
