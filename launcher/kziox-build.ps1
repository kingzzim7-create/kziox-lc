# KZIOX LC build: makes the KZIOX build of VIctory-NVIDIA from source in -BuildDir.
#  1. If the folder has no source yet, clone https://github.com/trustno1-coder/VIctory-NVIDIA there.
#  2. Put the source on the base commit in kziox-base.txt and apply kziox-build.patch (both beside this script).
#     If the patch is already applied, the source is left as it is.
#  3. If NVIDIA's DLSS files are missing, fetch them with the emulator's own scripts\get-nvidia-sdks.ps1
#     (from NVIDIA's GitHub).
#  4. cargo build --release --locked -p victory
# Progress goes to the error stream, which the launcher shows under PLAY.
param([Parameter(Mandatory)][string]$BuildDir)
# Continue: in Windows PowerShell 5, git's progress on stderr would otherwise stop the script.
$ErrorActionPreference = 'Continue'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
function Say([string]$t) { [Console]::Error.WriteLine($t) }
function Run-Git { & git.exe @args 2>&1 | ForEach-Object { Say "$_" }; if ($LASTEXITCODE) { throw "git $($args -join ' ') failed" } }

try {
    $patch = Join-Path $here 'kziox-build.patch'
    $base = (Get-Content (Join-Path $here 'kziox-base.txt') -TotalCount 1).Trim()
    if (-not (Get-Command git.exe -ErrorAction SilentlyContinue)) { throw 'Git is not installed (winget install Git.Git)' }
    if (-not (Get-Command cargo -ErrorAction SilentlyContinue)) { throw 'Rust is not installed (winget install Rustlang.Rustup)' }

    if (-not (Test-Path (Join-Path $BuildDir 'Cargo.toml'))) {
        Say 'Downloading the VIctory-NVIDIA source...'
        Run-Git clone https://github.com/trustno1-coder/VIctory-NVIDIA.git $BuildDir
    }
    & git.exe -C $BuildDir cat-file -e "$base^{commit}" 2>$null
    if ($LASTEXITCODE) { Say 'Fetching the base version...'; Git -C $BuildDir fetch origin }

    & git.exe -C $BuildDir apply --reverse --check $patch 2>$null
    if ($LASTEXITCODE -eq 0 -and (git.exe -C $BuildDir rev-parse HEAD) -like "$base*") {
        Say 'KZIOX changes already in place.'
    } else {
        Say "Setting the source to $base + KZIOX changes..."
        Run-Git -C $BuildDir checkout -f $base
        Run-Git -C $BuildDir apply --whitespace=nowarn $patch
    }

    # The KZIOX play script (PLAY uses it for the tuned switches, the report and LAST SESSION).
    $kz = Join-Path $here 'kz.ps1'
    if (Test-Path $kz) { Copy-Item $kz $BuildDir -Force }; $set = Join-Path $here "victory-settings.txt"; if ((Test-Path $set) -and -not (Test-Path (Join-Path $BuildDir "victory-settings.txt"))) { Copy-Item $set $BuildDir }

    $sl = Join-Path $BuildDir 'nvidia-sdk\Streamline\bin\x64\sl.interposer.dll'
    if (-not (Test-Path $sl)) {
        Say 'Getting the NVIDIA DLSS files (about 70 MB, from NVIDIA)...'
        & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $BuildDir 'scripts\get-nvidia-sdks.ps1') 2>&1 | ForEach-Object { Say "$_" }
    }

    Say 'Building (the first time takes a while)...'
    Push-Location $BuildDir
    & cargo build --release --locked -p victory
    $code = $LASTEXITCODE
    Pop-Location
    exit $code
} catch {
    Say "ERROR: $($_.Exception.Message)"
    exit 1
}
