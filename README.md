# KZIOX LC

A launcher for running GTA VI (your own Xbox Series dump) on PC with
[VIctory-NVIDIA](https://github.com/trustno1-coder/VIctory-NVIDIA), built from source.

- `launcher/` - the KZIOX LC app (PowerShell + WPF). Install with `Install-KZIOX.ps1`.
- `patches/` - local patches on top of VIctory-NVIDIA (speed tuning, F3 panel, title bar, NaN scrub).
- `kz.ps1` - the test-and-play script for the emulator folder.

No game files are kept here. Updates: `Publish-Update.ps1 -Version x.y.z -Notes '...'`.
