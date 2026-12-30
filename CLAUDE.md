# NoWarr

Crowd shooter for Android and Linux, Godot 4.8 (GDScript, Compatibility renderer).

## Rules
- Everything in the repository is in English: code, comments, tests, docs, commit messages.
- UI texts: the English original in the code is the translation key, German lives in `locale/de.po`. Wrap formatted texts in `Ui.t()`; plain label and button texts are translated automatically. The tests fail if a translation is missing.
- Stay distinct from "Total Battle": do not copy its look, names, texts or levels (no blue vs. red uniform figures, no light blue +1 walls, no numbered barrels).
- Enemies and bosses keep their lane and never follow the player. Choosing the lane is the point of the game: every enemy that slips past costs as much as a clash, so hordes come as narrow columns and recruits wait on the other side.
- Every two levels change the place, and nearly every level adds a new thing to shoot at (`LevelData.SECTIONS`, tracks in `tools/make_levels.gd`). A level takes 2 to 3.5 minutes and ends with a great horde. Only level 10 has a boss, right behind that horde.
- The first seconds of a level are a sense of achievement without any steering (`LevelData._opening`). Levels are easy: even a clumsy player should win, and squads that fall behind get help (`BattleSim.aid`).
- Things on the track show their state by their parts (bars, runes, candles), never by numbers.
- Only use assets with a clear free license. List every asset in `assets/CREDITS.md`.
- Game logic (`scripts/sim`) knows no nodes. The view (`scripts/view`) only reads state and `events`.

## Developing and testing
One project for Linux and Android: same code, same scenes, same renderer. Develop and test on Linux; the Android emulator is not needed.
Use platform checks (`OS.has_feature("mobile")`) only for the sensor and the screen cutout.

- Play: `godot --path .` (drag the mouse, arrow keys or A/D, Esc = pause; with tilt controls the keys simulate the sensor)
- **Check everything: `tools/check.sh`** (logic, UI, Linux build, screenshots in `build/shots/`)
- Logic only: `godot --headless --path . -s tests/run_tests.gd` (includes a bot that plays all levels)
- UI only: `xvfb-run -a godot --path . --audio-driver Dummy --resolution 360x780 -s tests/ui_flow.gd`
- Screenshot: `xvfb-run -a godot --path . --audio-driver Dummy --resolution 720x1560 -s tests/shot.gd -- battle 1 5,20 <folder>`

## Building
- Linux: `godot --headless --path . --export-debug Linux build/NoWarr.x86_64`
- Android: `godot --headless --path . --export-debug Phone build/NoWarr.apk` (arm64), preset `Emulator` for x86_64
- Regenerate levels: `godot --headless --path . -s tools/make_levels.gd`
- Rebake figures: `godot --headless --path . -s tools/bake_crowd.gd -- <folder with unpacked KayKit repos>`
- Regenerate surface textures (`detail_*.png`, `noise.png`): `python3 tools/make_textures.py`

`tools/setup_export.sh` installs Godot, the export templates and the export paths (expects the Android SDK in `/opt/android-sdk`).
APKs are signed with `tools/debug.keystore`, a debug-only key (password `android`) so that test APKs can be installed over each other. Never use it for the Play Store.
