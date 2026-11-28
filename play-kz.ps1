$env:VICTORY_DATA_DIR='D:\victory-data\data'
& "$PSScriptRoot\scripts\play-nvidia.ps1" -Exe D:\anybox\testgame\game_scarlett_master.exe -SeriesS -FrameGen -More @{VICTORY_VRAM_HOMES='2'; VICTORY_QUICK_FIND_BIG='1'; VICTORY_GUARD_REST='10000'}
