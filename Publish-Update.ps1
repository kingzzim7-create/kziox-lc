# Publishes a new version: every PC with KZIOX LC shows "Update available" on its next start.
#   .\Publish-Update.ps1 -Version 1.0.1 -Notes 'What changed, in one line'
param([Parameter(Mandatory)][string]$Version, [Parameter(Mandatory)][string]$Notes)
Set-Location $PSScriptRoot
Set-Content launcher\version.txt $Version
Set-Content launcher\whats-new.txt $Notes
git add -A
git commit -m "v$Version - $Notes"
git push
Write-Host "Published v$Version" -ForegroundColor Cyan
