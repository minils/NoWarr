# NoWarr: guide for agents

Crowd shooter for Android and Linux, Godot 4.8 (GDScript, Compatibility renderer). A squad runs up a track and shoots by itself, the player only steers left and right.
This file is the single source of instructions; `CLAUDE.md` just includes it.

## State (version 0.7.0)
Playable from start to end: map with 10 levels, 5 places, stars, upgrades, sound, swipe and tilt controls, English and German. All checks pass.
0.7.0 has not been run on a phone by the agent. An early 0.1.x build ran at 90 to 104 FPS on the owner's phone; much has been added since. Watch the FPS counter (bottom left, debug builds).

## Start here: four trial levels wait for the owner's verdict
The owner's verdict on 0.6.0 was: **"The levels are really boring now. Exactly the same thing happens every time. They only look different."** The reason: one formula (`_track()` in `tools/make_levels.gd`) builds every track, and nearly every section is "column on one side, cage on the other".

Agreed with the owner: every level gets **its own rule and is built by hand** in four acts (show the idea, make more of it, turn it around, climax). **Winning stays easy, stars are hard.** Four trial levels came first:

| Level | Rule | What it is about |
|---|---|---|
| 3 Pumpkin Field | `CHAIN` | Hordes are too tough to shoot, pumpkins set each other off, later they roll |
| 4 Harvest Road | `ESCORT` | A wagon drives ahead on its own lane and loses cargo when hit |
| 5 Court of Banners | `SIEGE` | The squad stands still, waves come, whoever slips past tears down banners |
| 7 Frost Pass | `FLIGHT` | An avalanche follows, walls of ice hold the squad up, thick parts hold frozen warriors |

Levels 1, 2, 6, 8, 9 and 10 still use the formula. **Ask for the verdict before converting them.** Ideas shown to the owner: 1 blow up a large prison, 2 night with lanterns to shoot at, 6 hunt a fleeing portal mage, 8 crystals that redirect shots, 9 altars that give and take, 10 the king interferes on the way and uses all rules. Two more ideas were put off for later: forks with a safe and a rich way, and choosing one of three gifts after every act.

Known weak spot: the simulated players of `tools/tune.gd` win stars more easily than intended (even "average" mostly gets three). Real players will tell; `star_at` in `tools/make_levels.gd` and the hordes in `scripts/data/levels` are the places to adjust.

## What the owner has asked for so far
Later wishes override earlier ones.
- Start with one warrior, +1 adds one, more warriors shoot more. Levels on a map, unlocked one after another. Fantasy style, weapon chests, coins, upgrades, sound.
- Enemies must **not** follow the player into another lane: "that is the whole point of the game".
- An enemy that slips past costs a warrior.
- A new style every few levels, and new things to shoot at. Fences that open under fire and free recruits were the owner's own example.
- The look since 0.5.0 was praised ("really cool"). Keep it.
- 0.5.0 (35 to 60 s per level) was "much too hard and much too short". Wanted: much, much longer, and the boss only in level 10.
- A sense of achievement right at the start of a level.
- 0.6.0 is long and easy, but boring. Do not answer that by simply making it hard or short again.
- For 0.7.0 they chose: own rule per level, winning easy and stars hard, trial levels before all ten.
- The owner writes German, so answer in German. They judge by playing on the phone: finish a round of work with an APK and say plainly what was not tested.

## Rules
- Everything in the repository is in English: code, comments, tests, docs, commit messages.
- UI texts: the English original in the code is the translation key, German lives in `locale/de.po`. Wrap formatted texts in `Ui.t()`; plain label and button texts are translated automatically. The tests fail if a translation is missing.
- Stay distinct from "Total Battle": do not copy its look, names, texts or levels (no blue vs. red uniform figures, no light blue +1 walls, no numbered barrels or gates).
- Enemies and bosses keep their lane and never follow the player.
- Things on the track show their state by their parts (bars, runes, candles), never by numbers.
- Only use assets with a clear free license. List every asset in `assets/CREDITS.md`.
- Game logic (`scripts/sim`) knows no nodes. The view (`scripts/view`) only reads state and `events`.
- One project for Linux and Android: same code, same scenes, same renderer. Use platform checks (`OS.has_feature("mobile")`) only for the sensor and the screen cutout.

Current design, open to change if it makes the game better: about 2 to 3.5 minutes per level, a new place every two levels, the opening without steering (`LevelData._opening`, `LevelBuilder.first_cage` and `wheat`), the great horde at the end of formula levels, help for weak squads (`BattleSim.aid`, and once per hand-made level reinforcements in `_rescue`). Failing the goal of a level costs stars, never the victory; the victory alone opens the next level. `tests/run_tests.gd` checks some of this; change those tests together with the design.

## Where things are
| Path | Content |
|---|---|
| `scripts/sim/battle_sim.gd` | All rules of a battle: 30 ticks per second, seeded. x runs across, z towards the squad (squad at 0, enemies negative). Things to shoot open live in `things` and are handled in `_open()` and `_touch()` |
| `scripts/sim/bot.gd` | Simple player for tests, balancing and screenshots. Teach it every new rule, otherwise its results mean nothing |
| `scripts/data/level_data.gd` | Level format; `_section()` turns each entry of `track` into enemies and things |
| `scripts/data/level_builder.gd`, `scripts/data/levels/` | Hand-made levels: one file each, with helpers for hordes, pumpkins, ice, halts and waves |
| `tools/make_levels.gd` | Table of all levels, writes `levels/*.tres`. Running it overwrites changes made by hand there |
| `scripts/view/battle.gd` | Draws the battle, effects, HUD, input |
| `scripts/view/thing_view.gd` | Look of cages, runes, bells and so on |
| `scripts/view/rule_view.gd` | Look of wagon, banners, gates and avalanche |
| `scripts/view/stage.gd`, `ambience.gd` | The five places: light, ground, scenery, sky, flying things |
| `scripts/view/crowd_renderer.gd`, `shaders/crowd.gdshader` | Hundreds of figures in one draw call, animation baked into textures |
| `scripts/ui/`, `scripts/autoload/` | Map, upgrades, settings; save game and audio |

**Adding a thing to shoot at:** name in `LevelData.SECTIONS`, layout in `_section()`, effect in `BattleSim._open()` and `_touch()`, look in `ThingView`, effects for its event in `battle.gd` `_consume()`, sound in `audio.gd`, behaviour in `bot.gd`, a unit test in `_things()`, then use it in `make_levels.gd`.

**Making a level by hand:** a file in `scripts/data/levels` that extends `LevelBuilder`, an entry in `MADE` in `make_levels.gd` (rule, length, range, stars, goal, hint), then run that tool. A new rule goes into `LevelData.Rule`, `BattleSim` (section "Rules of single levels", `score()`), `RuleView`, `bot.gd` and `_rules()` in the tests. Set `might` to 0 for everything in the opening, otherwise a fresh squad gets a thinned-out crowd.

## Developing and testing
- Play: `godot --path .` (drag the mouse, arrow keys or A/D, Esc = pause; with tilt controls the keys simulate the sensor)
- **Check everything: `tools/check.sh`** (logic, UI, Linux build, screenshots in `build/shots/`)
- Logic only: `godot --headless --path . -s tests/run_tests.gd` (includes a bot that plays all levels; also expects that standing still loses; `-- rules` skips the bot, `-- levels` runs only the bot)
- UI only: `xvfb-run -a godot --path . --audio-driver Dummy --resolution 360x780 -s tests/ui_flow.gd`
- Screenshot: `xvfb-run -a godot --path . --audio-driver Dummy --fixed-fps 60 --resolution 720x1560 -s tests/shot.gd -- battle 1 5,20 <folder>` (the folder must exist)
- Difficulty: `godot --headless --path . -s tools/tune.gd -- 1 3` (levels 1 to 3; run several ranges in parallel)

The bot measures difficulty, not fun. It won everything in 0.6.0, which the owner found boring, and nearly everything in 0.5.0, which the owner found far too hard.

Good to know:
- A script error in a `-s` script leaves Godot running idle, so always use `timeout`.
- Test builds have "Unlock all levels" in the settings on the map.
- "Can't load EGL dynamic library": `apt-get install libegl1 libegl-mesa0`.
- The Android emulator is not needed. It rendered the 3D world black, the real phone did not.
- After adding files run `godot --headless --path . --import` once, and commit the `.import` and `.uid` files.
- The JSON parse error in the test output is intended (corrupt save test).
- Without a GPU, frame rates in screenshots say nothing about the phone.

## Building
- Setup: `tools/setup_export.sh` installs Godot, the export templates and the export paths (expects a JDK and the Android SDK in `/opt/android-sdk`)
- Linux: `godot --headless --path . --export-debug Linux build/NoWarr.x86_64`
- Android: `godot --headless --path . --export-debug Phone build/NoWarr.apk` (arm64), preset `Emulator` for x86_64
- Raise the version for every APK handed out: `config/version` in `project.godot`, `version/name` and `version/code` in `export_presets.cfg`
- Regenerate levels: `godot --headless --path . -s tools/make_levels.gd`
- Rebake figures and props: `godot --headless --path . -s tools/bake_crowd.gd -- <folder with unpacked KayKit repos>` (packs are on GitHub, see `assets/CREDITS.md`)
- Regenerate surface textures (`detail_*.png`, `noise.png`): `python3 tools/make_textures.py`; music and generated sounds: `python3 tools/make_audio.py`

APKs are signed with `tools/debug.keystore`, a debug-only key (password `android`) so that test APKs can be installed over each other. Never use it for the Play Store.

## Loose ends
- Before a release: check the name "NoWarr" for trademark conflicts, create a real signing key.
- Unused since the last rebuilds: `boss_mage` and the props `b_arch_gate`, `b_fence_gate`, `b_plaque`, `b_shrine` in `assets/baked/`.
- Older commit messages are in German, new ones are in English.
