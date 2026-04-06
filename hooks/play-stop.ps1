# play-stop.ps1
# Plays a notification sound when Claude Code finishes responding,
# but only if the response took longer than $minSeconds.
# Volume scales linearly from $minVolume to $maxVolume
# over the range [$minSeconds .. $maxSeconds].
#
# Hook event: Stop
# Requires: "shell": "powershell" in the hook config.

# Sounds dir is the parent of the hooks dir
$soundsDir     = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$timestampFile = Join-Path $soundsDir '.prompt_time'
$soundFile     = Join-Path $soundsDir 'finished.wav'
$silentFile    = Join-Path $soundsDir 'silent.wav'

$minSeconds    = 0     # threshold: skip sound if response was shorter (sec)
$maxSeconds    = 15    # ceiling: always max volume above this (sec)
$minVolume     = 70    # 7%  volume for short responses (range 0..1000)
$maxVolume     = 300   # 30% volume for long responses  (range 0..1000)

if (-not (Test-Path $timestampFile)) { return }

$now     = [double]((Get-Date -UFormat %s) -replace ',', '.')
$then    = [double]((Get-Content $timestampFile) -replace ',', '.')
$elapsed = $now - $then

if ($elapsed -ge $minSeconds) {
    # Linear interpolation of volume based on elapsed time
    if ($elapsed -ge $maxSeconds) {
        $volume = $maxVolume
    } else {
        $ratio  = ($elapsed - $minSeconds) / ($maxSeconds - $minSeconds)  # 0.0 .. 1.0
        $volume = [int]($minVolume + $ratio * ($maxVolume - $minVolume))
    }

    Add-Type -Namespace Win32 -Name MCI -MemberDefinition @'
[DllImport("winmm.dll", CharSet=CharSet.Auto)]
public static extern int mciSendString(string cmd, System.Text.StringBuilder buf, int bufSize, System.IntPtr hwnd);
'@
    # Wake-up: play silence to activate Bluetooth/USB speakers
    [Win32.MCI]::mciSendString("open `"$silentFile`" type mpegvideo alias wake", $null, 0, 0)
    [Win32.MCI]::mciSendString("setaudio wake volume to 0", $null, 0, 0)
    [Win32.MCI]::mciSendString("play wake wait", $null, 0, 0)
    [Win32.MCI]::mciSendString("close wake", $null, 0, 0)
    # Play the actual notification at the calculated volume
    [Win32.MCI]::mciSendString("open `"$soundFile`" type mpegvideo alias snd", $null, 0, 0)
    [Win32.MCI]::mciSendString("setaudio snd volume to $volume", $null, 0, 0)
    [Win32.MCI]::mciSendString("play snd wait", $null, 0, 0)
    [Win32.MCI]::mciSendString("close snd", $null, 0, 0)
}
