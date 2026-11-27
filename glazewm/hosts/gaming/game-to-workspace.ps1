# Moves a just-started game's window to the Game workspace, fullscreen.
# Called by Playnite: Settings > Scripts > "Execute after a game is started"
# (set by hand, per Windows account):
#   if ($Game.InstallDirectory -and ($Game.Tags.Name -notcontains 'NoGlaze')) {
#       $dir = $Game.InstallDirectory.TrimEnd('\')
#       Start-Process powershell -WindowStyle Hidden -ArgumentList @(
#           '-NoProfile', '-ExecutionPolicy', 'Bypass',
#           '-File', "`"$env:USERPROFILE\.glzr\glazewm\game-to-workspace.ps1`"",
#           '-InstallDir', "`"$dir`""
#       )
#   }
param(
    [Parameter(Mandatory = $true)] [string]$InstallDir,
    [string]$Workspace = '10',
    [int]$TimeoutSeconds = 90
)

# Playnite is 32-bit, so its `powershell` is the 32-bit one (SysWOW64). There,
# Get-Process .Path is empty for every 64-bit process and nothing ever matches.
# Re-run in 64-bit PowerShell via Sysnative.
if ([Environment]::Is64BitOperatingSystem -and -not [Environment]::Is64BitProcess) {
    & "$env:windir\Sysnative\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy Bypass `
        -File $PSCommandPath -InstallDir $InstallDir -Workspace $Workspace -TimeoutSeconds $TimeoutSeconds
    exit $LASTEXITCODE
}

$logDir = Join-Path $env:USERPROFILE 'tmp'
New-Item -ItemType Directory -Force -Path $logDir | Out-Null
Start-Transcript -Path (Join-Path $logDir 'game-to-workspace.log') -Append | Out-Null
try {
    $glaze = 'C:\Program Files\glzr.io\GlazeWM\cli\glazewm.exe'
    $InstallDir = [IO.Path]::GetFullPath($InstallDir).TrimEnd('\') + '\'
    "InstallDir: $InstallDir"
    $deadline = (Get-Date).AddSeconds($TimeoutSeconds)

    while ((Get-Date) -lt $deadline) {
        $resp = & $glaze query windows | ConvertFrom-Json
        foreach ($w in $resp.data.windows) {
            $procs = Get-Process -Name $w.processName -ErrorAction SilentlyContinue
            foreach ($p in $procs) {
                "Checking $($w.processName) path=[$($p.Path)]"
                if ($p.Path -and $p.Path.StartsWith($InstallDir, [StringComparison]::OrdinalIgnoreCase)) {
                    & $glaze command --id $w.id set-fullscreen 2>&1
                    & $glaze command --id $w.id move --workspace $Workspace 2>&1
                    & $glaze command focus --workspace $Workspace 2>&1
                    exit 0
                }
            }
        }
        Start-Sleep -Seconds 1
    }
    "Timed out: no matching window"
    exit 1
}
finally {
    Stop-Transcript | Out-Null
}
