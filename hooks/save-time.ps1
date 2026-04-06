# save-time.ps1
# Saves the current Unix timestamp when the user submits a prompt.
# Used by play-stop.ps1 to calculate how long the response took.
#
# Hook event: UserPromptSubmit
# Requires: "shell": "powershell" in the hook config.

# Sounds dir is the parent of the hooks dir
$soundsDir     = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$timestampFile = Join-Path $soundsDir '.prompt_time'

Get-Date -UFormat %s | Out-File -NoNewline $timestampFile
