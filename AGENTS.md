# NoWarr: guide for agents

Crowd shooter for Android and Linux, Godot 4.8 (GDScript, Compatibility renderer). A squad runs up a track and shoots by itself, the player only steers left and right.
This file is the single source of instructions; `CLAUDE.md` just includes it.

## State (version 0.6.0)
Playable from start to end: map with 10 levels, 5 places, upgrades, sound, swipe and tilt controls, English and German. All checks pass.
0.6.0 has not been run on a phone by the agent. An early 0.1.x build ran at 90 to 104 FPS on the owner's phone; since then textures, shadows, up to 370 skeletons in the finale and squads of 130 were added. Watch the FPS counter (bottom left, debug builds).

## Start here: the levels are boring
The owner's verdict on 0.6.0: **"The levels are really boring now. Exactly the same thing happens every time. They only look different."** This is the most important open task. Likely causes, from reading the code:

1. **One formula builds every track.** `_track()` in `tools/make_levels.gd` puts a cage into almost every second slot, a chest into every ninth, a campfire into every ninth. Only the few special sections in between differ, and they repeat in a fixed order.
2. **Nearly every section is the same decision.** In `LevelData._section()` most kinds are "column on one side, cage on the other". A bell, a portal or a fence changes what is shot at, not what the player has to think about.
3. **There is no tension.** `BattleSim.aid()`, the grace distance and many captives keep everyone safe: in `tools/tune.gd` even a novice wins every level and loses almost nobody. The squad also grows far beyond what it needs.
4. **The arc is always the same.** Same opening, steady growth, great horde. Levels 1 to 9 have no other climax, no surprise and no goal of their own.

Ideas, none of them agreed with the owner: give every level its own rule or goal (escort, chase, defend, timed escape, darkness, moving track); hand-made set pieces instead of a formula; combinations that interact (pumpkin next to a fence, bell pushing a horde into pumpkins, crystal in front of an altar); real choices with consequences (class, weapon, route); changes of pace; mid-level events. Show the owner one or two really different levels early instead of redoing all ten.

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

Current design, open to change if it makes the game better: 2 to 3.5 minutes per level, a new place every two levels, the opening without steering (`LevelData._opening`), the great horde at the end, help for weak squads (`BattleSim.aid`). `tests/run_tests.gd` checks some of this; change those tests together with the design.

## Where things are
| Path | Content |
|---|---|
| `scripts/sim/battle_sim.gd` | All rules of a battle: 30 ticks per second, seeded. x runs across, z towards the squad (squad at 0, enemies negative). Things to shoot open live in `things` and are handled in `_open()` and `_touch()` |
| `scripts/sim/bot.gd` | Simple player for tests, balancing and screenshots. Teach it every new rule, otherwise its results mean nothing |
| `scripts/data/level_data.gd` | Level format; `_section()` turns each entry of `track` into enemies and things |
| `tools/make_levels.gd` | Table of all levels, writes `levels/*.tres`. Running it overwrites changes made by hand there |
| `scripts/view/battle.gd` | Draws the battle, effects, HUD, input |
| `scripts/view/thing_view.gd` | Look of cages, runes, bells and so on |
| `scripts/view/stage.gd`, `ambience.gd` | The five places: light, ground, scenery, sky, flying things |
| `scripts/view/crowd_renderer.gd`, `shaders/crowd.gdshader` | Hundreds of figures in one draw call, animation baked into textures |
| `scripts/ui/`, `scripts/autoload/` | Map, upgrades, settings; save game and audio |

**Adding a thing to shoot at:** name in `LevelData.SECTIONS`, layout in `_section()`, effect in `BattleSim._open()` and `_touch()`, look in `ThingView`, effects for its event in `battle.gd` `_consume()`, sound in `audio.gd`, behaviour in `bot.gd`, a unit test in `_things()`, then use it in `make_levels.gd`.

## Developing and testing
- Play: `godot --path .` (drag the mouse, arrow keys or A/D, Esc = pause; with tilt controls the keys simulate the sensor)
- **Check everything: `tools/check.sh`** (logic, UI, Linux build, screenshots in `build/shots/`)
- Logic only: `godot --headless --path . -s tests/run_tests.gd` (includes a bot that plays all levels; also expects that standing still loses)
- UI only: `xvfb-run -a godot --path . --audio-driver Dummy --resolution 360x780 -s tests/ui_flow.gd`
- Screenshot: `xvfb-run -a godot --path . --audio-driver Dummy --fixed-fps 60 --resolution 720x1560 -s tests/shot.gd -- battle 1 5,20 <folder>` (the folder must exist)
- Difficulty: `godot --headless --path . -s tools/tune.gd -- 1 3` (levels 1 to 3; run several ranges in parallel)

The bot measures difficulty, not fun. It won everything in 0.6.0, which the owner found boring, and nearly everything in 0.5.0, which the owner found far too hard.

Good to know:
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
