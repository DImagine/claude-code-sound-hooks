# install.ps1
# Installs claude-code-sound-hooks into ~/.claude/hooks/sounds/
# and merges hook entries into ~/.claude/settings.json.
#
# Usage: powershell -ExecutionPolicy Bypass -File install.ps1

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$sourceDir = $PSScriptRoot
$targetDir = Join-Path $env:USERPROFILE '.claude\hooks\sounds'
$settingsFile = Join-Path $env:USERPROFILE '.claude\settings.json'

# --- Copy files ---

Write-Host "Installing sound hooks to $targetDir ..." -ForegroundColor Cyan

if (-not (Test-Path $targetDir)) {
    New-Item -ItemType Directory -Path $targetDir -Force | Out-Null
}

# Copy sounds
$soundsSrc = Join-Path $sourceDir 'sounds'
foreach ($file in Get-ChildItem -Path $soundsSrc -Filter '*.wav') {
    Copy-Item $file.FullName -Destination $targetDir -Force
    Write-Host "  Copied $($file.Name)" -ForegroundColor Gray
}

# Copy hooks (scripts)
$hooksTargetDir = Join-Path $targetDir 'hooks'
if (-not (Test-Path $hooksTargetDir)) {
    New-Item -ItemType Directory -Path $hooksTargetDir -Force | Out-Null
}
$hooksSrc = Join-Path $sourceDir 'hooks'
foreach ($file in Get-ChildItem -Path $hooksSrc -Filter '*.ps1') {
    Copy-Item $file.FullName -Destination $hooksTargetDir -Force
    Write-Host "  Copied $($file.Name)" -ForegroundColor Gray
}

Write-Host "Files copied." -ForegroundColor Green

# --- Merge hooks into settings.json ---

Write-Host ""
Write-Host "Configuring hooks in $settingsFile ..." -ForegroundColor Cyan

# Use $targetDir directly — ConvertTo-Json handles backslash escaping automatically.
# Do NOT pre-escape with -replace '\\','\\' as that causes double-escaping in the output JSON.
$hooksPrefix = $targetDir

$newHooks = @{
    UserPromptSubmit = @(
        @{ hooks = @(
            @{ type = 'command'; command = "powershell -ExecutionPolicy Bypass -File `"$hooksPrefix\hooks\save-time.ps1`""; timeout = 5 }
        )}
    )
    Stop = @(
        @{ hooks = @(
            @{ type = 'command'; command = "powershell -ExecutionPolicy Bypass -File `"$hooksPrefix\hooks\play-stop.ps1`""; timeout = 10 }
        )}
    )
    PostToolUseFailure = @(
        @{ hooks = @(
            @{ type = 'command'; command = "powershell -ExecutionPolicy Bypass -File `"$hooksPrefix\hooks\play-error.ps1`""; timeout = 10 }
        )}
    )
    PermissionRequest = @(
        @{ hooks = @(
            @{ type = 'command'; command = "powershell -ExecutionPolicy Bypass -File `"$hooksPrefix\hooks\play-wait.ps1`""; timeout = 10 }
        )}
    )
    Notification = @(
        @{ hooks = @(
            @{ type = 'command'; command = "powershell -ExecutionPolicy Bypass -File `"$hooksPrefix\hooks\play-wait.ps1`""; timeout = 10 }
        )}
    )
}

if (Test-Path $settingsFile) {
    $settings = Get-Content $settingsFile -Raw | ConvertFrom-Json
} else {
    $settings = [PSCustomObject]@{}
}

# Ensure the "hooks" key exists
if (-not ($settings.PSObject.Properties.Name -contains 'hooks')) {
    $settings | Add-Member -NotePropertyName 'hooks' -NotePropertyValue ([PSCustomObject]@{})
}

# Merge each hook event (adds new, preserves existing non-sound hooks)
foreach ($event in $newHooks.Keys) {
    $settings.hooks | Add-Member -NotePropertyName $event -NotePropertyValue $newHooks[$event] -Force
}

$json = $settings | ConvertTo-Json -Depth 10
# Write UTF-8 without BOM — some tools (including Claude Code) may fail to parse BOM-prefixed JSON
$utf8NoBom = New-Object System.Text.UTF8Encoding $false
[System.IO.File]::WriteAllText($settingsFile, $json, $utf8NoBom)

Write-Host "Hooks configured." -ForegroundColor Green
Write-Host ""
Write-Host "Installation complete! Restart Claude Code to apply." -ForegroundColor Green
Write-Host ""
Write-Host "To adjust volume and timing, edit the variables at the top of:" -ForegroundColor Yellow
Write-Host "  $hooksTargetDir\play-stop.ps1" -ForegroundColor Yellow
