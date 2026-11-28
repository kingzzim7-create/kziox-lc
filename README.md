# KZIOX LC

A launcher for playing GTA VI (**your own** Xbox Series dump) on PC with
[VIctory-NVIDIA](https://github.com/trustno1-coder/VIctory-NVIDIA) plus the KZIOX changes, built from source on your PC.
No game files are included or provided.

**Built and tuned for: NVIDIA RTX 4060 Ti 8 GB + Ryzen 7 5800X + 32 GB RAM** (16-19 fps driving, DLSS + frame generation).
Other NVIDIA RTX cards should run it too; results will differ.

## Install

1. You need **Git** and **Rust**. In PowerShell:
   ```
   winget install Git.Git
   winget install Rustlang.Rustup
   winget install Microsoft.VisualStudio.2022.BuildTools --override "--passive --add Microsoft.VisualStudio.Workload.VCTools --includeRecommended"
   ```
   Then close and reopen PowerShell.
2. Download this repo: **[kziox-lc-main.zip](https://github.com/kingzzim7-create/kziox-lc/archive/refs/heads/main.zip)** and extract it.
3. In the extracted folder, right-click `Install-KZIOX.ps1` → **Run with PowerShell**.
   A **KZIOX LC** icon appears on the desktop and in the Start menu.

## First start

1. Folder page → Game files → **Change folder...** → the folder with your `game_scarlett_master.exe`.
2. Folder page → **Build**. The first build downloads VIctory-NVIDIA and NVIDIA's DLSS files and compiles (takes a while).
3. **PLAY.** Close the game with the window X so the session report is written.

Updates show as a banner in the launcher; **Update now** installs them and rebuilds automatically.

## Files

- `launcher/` - the app, the build script, `kziox-build.patch` (the KZIOX changes on top of the commit in `kziox-base.txt`).
- `kz.ps1` - the play script (tuned switches, report, history).
- `Publish-Update.ps1 -Version x.y.z -Notes '...'` - for the maintainer: publish an update.
