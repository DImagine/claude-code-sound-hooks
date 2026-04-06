# play-wait.ps1
# Plays a notification sound when Claude Code needs user attention
# (permission request or notification).
#
# Hook events: PermissionRequest, Notification
# Requires: "shell": "powershell" in the hook config.

# Sounds dir is the parent of the hooks dir
$soundsDir  = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$soundFile  = Join-Path $soundsDir 'wait.wav'
$silentFile = Join-Path $soundsDir 'silent.wav'
$volume     = 300   # 30% (range 0..1000)

Add-Type -Namespace Win32 -Name MCI -MemberDefinition @'
[DllImport("winmm.dll", CharSet=CharSet.Auto)]
public static extern int mciSendString(string cmd, System.Text.StringBuilder buf, int bufSize, System.IntPtr hwnd);
'@
# Wake-up: play silence to activate Bluetooth/USB speakers
[Win32.MCI]::mciSendString("open `"$silentFile`" type mpegvideo alias wake", $null, 0, 0)
[Win32.MCI]::mciSendString("setaudio wake volume to 0", $null, 0, 0)
[Win32.MCI]::mciSendString("play wake wait", $null, 0, 0)
[Win32.MCI]::mciSendString("close wake", $null, 0, 0)
# Play the attention sound
[Win32.MCI]::mciSendString("open `"$soundFile`" type mpegvideo alias snd", $null, 0, 0)
[Win32.MCI]::mciSendString("setaudio snd volume to $volume", $null, 0, 0)
[Win32.MCI]::mciSendString("play snd wait", $null, 0, 0)
[Win32.MCI]::mciSendString("close snd", $null, 0, 0)
