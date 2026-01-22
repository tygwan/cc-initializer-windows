<p align="center">
  <img src="https://img.shields.io/badge/Claude_Code-Windows-0078D4?style=for-the-badge&logo=windows&logoColor=white" alt="Claude Code Windows"/>
</p>

<h1 align="center">cc-initializer-windows</h1>

<p align="center">
  <strong>Claude Code Configuration Framework - Windows Native Edition</strong>
</p>

<p align="center">
  <a href="https://github.com/tygwan/cc-initializer-windows/releases"><img src="https://img.shields.io/badge/version-5.0.0-blue?style=flat-square" alt="Version"/></a>
  <a href="https://github.com/tygwan/cc-initializer"><img src="https://img.shields.io/badge/base-cc--initializer%20v4.5-purple?style=flat-square" alt="Base"/></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-green?style=flat-square" alt="License"/></a>
</p>

<p align="center">
  Windows 네이티브 PowerShell hooks - CRLF 문제 없이 바로 사용
</p>

---

## Why Windows Edition?

| Issue | Unix Version | Windows Edition |
|-------|--------------|-----------------|
| CRLF line endings | Hook 실행 실패 | PowerShell - CRLF 무관 |
| Shell scripts | Bash 필요 (WSL/Git Bash) | PowerShell 네이티브 |
| chmod | Windows에서 불필요 | 자동 실행 가능 |

---

## Architecture

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                      cc-initializer-windows v5.0                             │
├─────────────────────────────────────────────────────────────────────────────┤
│                                                                              │
│   ┌───────────────────────────────────────────────────────────────────┐     │
│   │                    PowerShell Hooks (5)                           │     │
│   │                                                                    │     │
│   │  pre-tool-use-safety.ps1    Dangerous command blocking           │     │
│   │  post-tool-use-tracker.ps1  Usage metrics & session tracking      │     │
│   │  phase-progress.ps1         Auto progress updates                 │     │
│   │  auto-doc-sync.ps1          CHANGELOG & README sync               │     │
│   │  notification-handler.ps1   Event notifications                   │     │
│   │                                                                    │     │
│   └───────────────────────────────────────────────────────────────────┘     │
│                                    +                                         │
│   ┌───────────────────────────────────────────────────────────────────┐     │
│   │                    cc-initializer (Base)                          │     │
│   │                                                                    │     │
│   │    Agents 25 │ Skills 18 │ Commands 6 │ Templates                 │     │
│   │                                                                    │     │
│   └───────────────────────────────────────────────────────────────────┘     │
│                                                                              │
└─────────────────────────────────────────────────────────────────────────────┘
```

---

## Quick Start

### PowerShell

```powershell
# Clone
git clone https://github.com/tygwan/cc-initializer-windows.git

# Copy to your project
Copy-Item -Recurse cc-initializer-windows\.claude your-project\

# Start Claude Code
cd your-project
claude
```

### Initialize

```
/init --full
```

---

## PowerShell Hooks

All hooks are native PowerShell scripts (`.ps1`) - no CRLF issues!

| Hook | Purpose |
|------|---------|
| `pre-tool-use-safety.ps1` | 위험 명령 차단 |
| `post-tool-use-tracker.ps1` | 사용량 추적 (JSONL) |
| `phase-progress.ps1` | 진행률 자동 업데이트 |
| `auto-doc-sync.ps1` | CHANGELOG 자동 동기화 |
| `notification-handler.ps1` | 알림 처리 |

### Hook Execution

```json
{
  "hooks": {
    "PreToolUse": [{
      "matcher": "Bash",
      "hooks": [{
        "type": "command",
        "command": "powershell -ExecutionPolicy Bypass -File .claude/hooks/pre-tool-use-safety.ps1 Bash"
      }]
    }]
  }
}
```

---

## Components

<table>
<tr>
<td width="50%" valign="top">

### From Base Framework

| Type | Count |
|:----:|:-----:|
| Agents | 25 |
| Skills | 18 |
| Commands | 6 |

All features inherited:
- `/init` `/feature` `/release`
- `/gh` `/analytics` `/sprint`
- Phase tracking, Git workflows

</td>
<td width="50%" valign="top">

### Windows Specific

| Component | Format |
|-----------|--------|
| Hooks | `.ps1` (PowerShell) |
| Examples | PowerShell syntax |
| Line endings | CRLF OK |

```powershell
# Example: JSON validation
Get-Content ".claude/settings.json" |
  ConvertFrom-Json
```

</td>
</tr>
</table>

---

## PowerShell Examples

### Validate Configuration

```powershell
# Check settings.json
try {
    Get-Content ".claude/settings.json" -Raw | ConvertFrom-Json
    Write-Host "Valid JSON" -ForegroundColor Green
} catch {
    Write-Host "Invalid JSON" -ForegroundColor Red
}
```

### Find Files

```powershell
# Instead of: find . -name "*.md"
Get-ChildItem -Recurse -Filter "*.md"

# Instead of: grep -r "pattern"
Select-String -Path "*.ts" -Pattern "pattern"
```

### Git Operations

```powershell
# Branch name extraction
$Branch = git branch --show-current
$Feature = $Branch -replace "feature/", ""

# Create PR
gh pr create --base main --title "feat: $Feature"
```

---

## Migration from Unix Version

If you already have cc-initializer with CRLF issues:

```powershell
# Option 1: Replace hooks only
Remove-Item .claude\hooks\*.sh
Copy-Item cc-initializer-windows\.claude\hooks\*.ps1 .claude\hooks\

# Option 2: Update settings.json hooks section
# Change: .sh → .ps1
# Add: powershell -ExecutionPolicy Bypass -File
```

---

## Version Comparison

| Feature | cc-initializer | cc-initializer-windows |
|---------|:-------------:|:----------------------:|
| Base Framework | ✅ | ✅ |
| Hooks Format | Bash (.sh) | PowerShell (.ps1) |
| CRLF Safe | ❌ | ✅ |
| WSL Required | ✅ | ❌ |
| Native Windows | ❌ | ✅ |

---

## Requirements

- **Windows 10/11** with PowerShell 5.1+
- **Git** for Windows
- **Claude Code** CLI
- **gh** CLI (optional, for GitHub features)

---

## Troubleshooting

### Execution Policy Error

```powershell
# If scripts are blocked
Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser
```

### Hook Not Running

```powershell
# Verify hook exists
Test-Path ".claude/hooks/pre-tool-use-safety.ps1"

# Test hook manually
powershell -ExecutionPolicy Bypass -File .claude/hooks/pre-tool-use-safety.ps1 Bash "test"
```

---

## Links

<p align="center">
  <a href="https://github.com/tygwan/cc-initializer">cc-initializer (Unix)</a> •
  <a href="https://github.com/tygwan/cc-initializer-tmux">cc-initializer-tmux</a> •
  <a href="https://github.com/tygwan/cc-initializer-obsidian">cc-initializer-obsidian</a> •
  <a href="https://github.com/tygwan/cc-initializer-windows/releases">Releases</a>
</p>

---

<p align="center">
  MIT License
</p>
