# KZ launcher for VIctory-latest (trustno1-coder's VIctory-NVIDIA, foxhound base) on Zimaam's PC:
# RTX 4060 Ti 8 GB, Ryzen 7 5800X, 32 GB. Builds only what changed, plays with the tuned switches,
# then prints a report and keeps a history of every run so runs can be compared.
#
#   .\kz.ps1                          play (release build, fastest)
#   .\kz.ps1 -Diag                    diagnostics build: also logs WHY draws are dropped
#   .\kz.ps1 -Patch a,b               apply a.patch and b.patch first (Downloads or .\patches), skipped if already in
#   .\kz.ps1 -AB VICTORY_X            diagnostics build; switch VICTORY_X flips on/off every 20 s, report compares
#   .\kz.ps1 -More @{VICTORY_X='1'}   extra or changed switches for this run
#   .\kz.ps1 -NoFG                    without frame generation
#   .\kz.ps1 -Note 'shop test'        a note kept with this run in the history
#   .\kz.ps1 -History                 just show the last runs and stop
#   .\kz.ps1 -Update                  show what the original project changed since this copy (changes nothing)
#
# Close the game with the window X: the report needs the log to end normally.
param(
    [switch]$Diag,
    [string[]]$Patch = @(),
    [string]$AB,
    [hashtable]$More = @{},
    [switch]$NoFG,
    [string]$Note = '',
    [switch]$History,
    [switch]$Update,
    [string]$Game = 'D:\anybox\testgame\game_scarlett_master.exe',
    [string]$Saves = 'D:\victory-data\data'
)
$ErrorActionPreference = 'Continue'
$repo = $PSScriptRoot
Set-Location $repo
$game = $Game
$env:VICTORY_DATA_DIR = $Saves      # your saves
$historyFile = Join-Path $repo 'kz-history.csv'

function Show-History([int]$n = 8) {
    if (-not (Test-Path $historyFile)) { Write-Host '   no runs yet'; return }
    Import-Csv $historyFile | Select-Object -Last $n | Format-Table When, Build, Fps, Draws, UsPerDraw, Dropped, Patches, Note -AutoSize | Out-String | Write-Host
}

if ($History) { Show-History 20; return }

if ($Update) {
    git fetch --quiet origin
    $behind = git rev-list --count HEAD..origin/main
    Write-Host "== The original project has $behind new commit(s) since this copy:"
    git log --oneline HEAD..origin/main | Select-Object -First 25 | ForEach-Object { "   $_" }
    Write-Host '   (nothing was changed here; send me this list and I will check what is worth taking)'
    return
}

# --- checks before building ---
if (-not (Test-Path $game)) { Write-Host "== No game at $game"; return }
if (-not (Test-Path (Join-Path $repo 'nvidia-sdk\Streamline\bin\x64\sl.interposer.dll'))) {
    Write-Host '== DLSS files missing: run .\Get-NVIDIA-DLSS.cmd once, then start this again'; return
}
$free = (Get-PSDrive C).Free / 1GB
if ($free -lt 10) { Write-Host ("== Warning: only {0:N0} GB free on C: (builds and caches need room)" -f $free) }

# --- patches ---
$applied = @()
foreach ($p in $Patch) {
    $name = $p -replace '\.patch$', ''
    $file = @("$env:USERPROFILE\Downloads\$name.patch", "$repo\patches\$name.patch") | Where-Object { Test-Path $_ } | Select-Object -First 1
    if (-not $file) { Write-Host "== No $name.patch in Downloads or .\patches"; return }
    git apply --reverse --check $file 2>$null
    if ($LASTEXITCODE -eq 0) { Write-Host "== $name already in"; $applied += $name; continue }
    git apply $file
    if ($LASTEXITCODE -ne 0) { Write-Host "== $name did NOT apply: send me the lines above"; return }
    New-Item -ItemType Directory -Force "$repo\patches" | Out-Null
    if ($file -notlike "$repo\patches\*") { Copy-Item $file "$repo\patches\$name.patch" -Force }
    Write-Host "== $name applied"
    $applied += $name
}

# --- build (only what changed) ---
if ($AB) { $Diag = $true }
$build = if ($Diag) { 'diag' } else { 'release' }
Write-Host "== Build ($build): only what changed is rebuilt"
$t0 = Get-Date
if ($Diag) { cargo build --locked --profile diag -p victory --features diagnostics }
else { cargo build --release --locked -p victory }
if ($LASTEXITCODE -ne 0) { Write-Host '== BUILD FAILED: send me a screenshot of the red lines'; return }
Write-Host ("   built in {0:N0} s" -f ((Get-Date) - $t0).TotalSeconds)

# --- switches tuned for this PC ---
$switches = @{
    VICTORY_VRAM_HOMES     = '2'       # GPU-only buffers live in VRAM (copy-back 29 -> 11 MB a frame)
    VICTORY_QUICK_FIND_BIG = '1'       # bigger per-thread buffer lookup cache
    VICTORY_GUARD_REST     = '10000'   # guard lock: 10 ms rest (measured best of 3/10/15/30)
    VICTORY_LIST_KEEP      = '0'       # off: with it on, shaded areas lost their light (black); off is also faster
    VICTORY_ACTIVATE_RAYS  = '1'       # on: official 11-28 (no pink plants; rt-trace2 keeps shops clear)
    VICTORY_HELPER_PRIORITY = '1'      # helpers not stuck behind the game's threads (8.6 -> 9.6 fps)
    VICTORY_PASSES_HOT     = '1'       # helpers woken per frame (longest frame 525 -> 145 ms)
    VICTORY_KEEP_SHOWN     = '2'       # old texture instead of black while the new one uploads
    VICTORY_AMBIENT_REFLECT = '2'
    VICTORY_AMBIENT_REFLECT_IN = 'CS_TemporalResolve2_Opaque,CS_TemporalResolve1_Alpha'
    VICTORY_RAYMISS_KEEP = '1'
    VICTORY_AMBIENT = 'estimate:1:0.15'
    VICTORY_RT_MISS = '0'
    VICTORY_LAZY_COMPARE_MB = '0'
    VICTORY_LAZY_NARROW = '1'
    VICTORY_AMBIENT_SHADE  = '0.5,0.6' # half the corner darkening of the fill light (code default 1.0)
}
if ($AB) { $switches['VICTORY_AB'] = "20,$AB" }
foreach ($k in $More.Keys) { $switches[$k] = $More[$k] }
Write-Host ('== Switches: ' + (($switches.GetEnumerator() | Sort-Object Key | ForEach-Object { "$($_.Key)=$($_.Value)" }) -join ' '))

# --- play ---
$started = Get-Date
# (play-foxhound.ps1 itself: play-nvidia.ps1 passes its arguments on by position, which loses -More.)
& "$repo\scripts\play-foxhound.ps1" -Exe $game -SeriesS -FrameGen:(-not $NoFG) -Build $build -More $switches

# --- report ---
Write-Host ''
Write-Host '== Report'
$log = Get-ChildItem "$env:LOCALAPPDATA\victory\logs\victory-nvidia-*.log" -ErrorAction SilentlyContinue |
    Where-Object { $_.LastWriteTime -gt $started } | Sort-Object LastWriteTime | Select-Object -Last 1
if (-not $log) { Write-Host '   no log from this run'; return }
Write-Host "   log: $($log.FullName)"
$lines = Select-String ' fps, ([\d.]+) ms/frame.*?([\d.]+) draws/frame, dropped (\d+)' $log.FullName |
    Where-Object { [double]$_.Matches[0].Groups[2].Value -gt 1000 }
$fps = 0; $draws = 0; $perDraw = 0; $dropped = 0
if ($lines) {
    $median = { param($xs) $s = $xs | Sort-Object; $s[[int]($s.Count / 2)] }
    $fps = & $median ($lines | ForEach-Object { 1000 / [double]$_.Matches[0].Groups[1].Value })
    $draws = & $median ($lines | ForEach-Object { [double]$_.Matches[0].Groups[2].Value })
    $perDraw = & $median ($lines | ForEach-Object { 1000 * [double]$_.Matches[0].Groups[1].Value / [double]$_.Matches[0].Groups[2].Value })
    $dropped = & $median ($lines | ForEach-Object { [double]$_.Matches[0].Groups[3].Value })
    '   in game: median {0:N1} fps, {1:N0} draws, {2:N2} us per draw, {3:N0} dropped ({4} readings of 5 s)' -f $fps, $draws, $perDraw, $dropped, $lines.Count | Write-Host
    $worst = $lines | ForEach-Object { 1000 / [double]$_.Matches[0].Groups[1].Value } | Sort-Object | Select-Object -First 1
    '   worst 5 s: {0:N1} fps' -f $worst | Write-Host
} else { Write-Host '   no gameplay readings (under 1,000 draws the whole run?)' }

$bad = Select-String 'does not translate|pipeline refused|no host pipeline:' $log.FullName
if ($bad) {
    $kinds = $bad | ForEach-Object { if ($_.Line -match 'hash=(\w+)') { $Matches[1] } else { 'other' } } | Sort-Object -Unique
    Write-Host "   shader problems: $($kinds -join ', ')"
} else { Write-Host '   shader problems: none' }

$why = Select-String 'dropped ([\d.]+)/frame without a host pipeline: (.*)' $log.FullName | Select-Object -Last 40
if ($why) {
    Write-Host '   why draws were dropped (last report):'
    $why | Group-Object { $_.Matches[0].Groups[2].Value } | ForEach-Object { $_.Group[-1] } |
        Sort-Object { -[double]$_.Matches[0].Groups[1].Value } | Select-Object -First 8 |
        ForEach-Object { '     {0,7:N1}/frame  {1}' -f [double]$_.Matches[0].Groups[1].Value, $_.Matches[0].Groups[2].Value.Substring(0, [Math]::Min(150, $_.Matches[0].Groups[2].Value.Length)) } | Write-Host
} elseif (-not $Diag) { Write-Host '   (run with -Diag to see why draws are dropped)' }

if ($AB) {
    $phases = Select-String 'A/B phase (\d+) bits (\d+) on \[(.*?)\]: (\d+) frames, mean ([\d.]+) ms, median ([\d.]+), p90 ([\d.]+), (\d+) draws' $log.FullName |
        Where-Object { [int]$_.Matches[0].Groups[8].Value -gt 1000 }
    $on = @(); $off = @()
    foreach ($p in $phases) {
        $g = $p.Matches[0].Groups; $us = 1000 * [double]$g[6].Value / [double]$g[8].Value
        if ($g[2].Value -eq '1') { $on += $us } else { $off += $us }
    }
    if ($on.Count -and $off.Count) {
        $mOn = ($on | Measure-Object -Average).Average; $mOff = ($off | Measure-Object -Average).Average
        '   A/B {0}: ON {1:N2} us/draw ({2} phases), OFF {3:N2} ({4} phases): {5}' -f $AB, $mOn, $on.Count, $mOff, $off.Count, $(if ($mOn -lt $mOff * 0.97) { 'ON is faster' } elseif ($mOff -lt $mOn * 0.97) { 'OFF is faster' } else { 'no clear difference' }) | Write-Host
    } else { Write-Host '   A/B: not enough gameplay phases (play at least 2 minutes)' }
}

$crash = Select-String 'unhandled exception|panicked|device removed|DEVICE_REMOVED' $log.FullName | Select-Object -First 2
if ($crash) { foreach ($c in $crash) { Write-Host "   CRASH: $($c.Line.Substring(0, [Math]::Min(200, $c.Line.Length)))" } } else { Write-Host '   no crash' }

# --- history ---
$row = [pscustomobject]@{
    When      = $started.ToString('MM-dd HH:mm')
    Build     = $build + $(if ($NoFG) { ' noFG' } else { '' })
    Fps       = '{0:N1}' -f $fps
    Draws     = '{0:N0}' -f $draws
    UsPerDraw = '{0:N2}' -f $perDraw
    Dropped   = '{0:N0}' -f $dropped
    Patches   = ($applied -join '+')
    Note      = $(if ($AB) { "AB $AB $Note" } else { $Note })
}
$row | Export-Csv $historyFile -Append -NoTypeInformation
Write-Host ''
Write-Host '== Last runs (lower us per draw = faster for the same scene)'
Show-History 6
