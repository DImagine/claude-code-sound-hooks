# save-time.ps1
# Saves the current Unix timestamp when the user submits a prompt.
# Used by play-stop.ps1 to calculate how long the response took.
#
# Hook event: UserPromptSubmit
# Requires: "shell": "powershell" in the hook config.

$timestampFile = Join-Path $PSScriptRoot '..\sounds\.prompt_time'

Get-Date -UFormat %s | Out-File -NoNewline $timestampFile
