# Installs KZIOX LC like an app: into %LOCALAPPDATA%\KZIOX LC, with a Desktop and a Start menu
# shortcut (icon, no console window). Your settings (KZIOX-Launcher.json) are kept.
# After this the launcher updates itself from github.com/kingzzim7-create/kziox-lc (an Update button).
$from = Join-Path (Split-Path -Parent $MyInvocation.MyCommand.Path) 'launcher'
$to = Join-Path $env:LOCALAPPDATA 'KZIOX LC'
New-Item -ItemType Directory -Force $to | Out-Null
foreach ($f in Get-ChildItem $from -File) { Copy-Item $f.FullName $to -Force; Unblock-File (Join-Path $to $f.Name) }
$ps = Join-Path $env:WINDIR 'System32\WindowsPowerShell\v1.0\powershell.exe'
$shell = New-Object -ComObject WScript.Shell
foreach ($dir in @([Environment]::GetFolderPath('Desktop'), [Environment]::GetFolderPath('Programs'))) {
    $lnk = $shell.CreateShortcut((Join-Path $dir 'KZIOX LC.lnk'))
    $lnk.TargetPath = $ps
    $lnk.Arguments = "-NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden -File `"$to\KZIOX-Launcher.ps1`""
    $lnk.WorkingDirectory = $to
    $lnk.IconLocation = "$to\kziox.ico"
    $lnk.Description = 'KZIOX LC - GTA VI launcher'
    $lnk.Save()
}
Write-Host "KZIOX LC installed in $to" -ForegroundColor Cyan
Write-Host 'Open it from the Desktop icon or the Start menu (type KZIOX). Right-click the Start menu entry to pin it.'
