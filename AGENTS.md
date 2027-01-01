# NoWarr: guide for agents

Crowd shooter for Android and Linux, Godot 4.8 (GDScript, Compatibility renderer). A squad runs up a track and shoots by itself, the player only steers left and right.
This file is the single source of instructions; `CLAUDE.md` just includes it.

## State (version 0.9.1)
Playable from start to end: map with 10 levels, 5 places, stars, upgrades, sound, swipe and tilt controls, English and German. All checks pass.
0.9.1 has not been run on a phone by the agent. An early 0.1.x build ran at 90 to 104 FPS on the owner's phone. Load per picture, counted without a GPU in levels 1, 2, 3 and 6: 150 to 270 draw calls and up to 1.1 million triangles, against 95 to 240 and 0.9 million in 0.8.0. Most triangles are warriors (2400 each, a skeleton has 570). Watch the FPS counter (bottom left, debug builds).

## Start here: first good verdict, levels 3 to 10 still open
On 0.9.1 the owner said (2027-01-01): **"Plays quite cool now. I have played the first 2 levels, they were fun."** So levels 1 and 2 are the reference for what works. There is no verdict on 3 to 10 yet.

**The verdicts on 0.5.0 to 0.7.0 were most likely about broken builds.** Every export silently lost the list of what happens in a level (`track`, later `specials`), because its default was `[]` instead of `PackedStringArray()`. The project was fine, so no test noticed. Found on 2026-12-31, when the owner reported that no enemies came in level 1 of 0.9.0. Exporting the old versions again showed what was left:

| Version | Events in level 1, project and export | Affected |
|---|---|---|
| 0.5.0 | 182, 103 | all levels: three warriors against the great horde, nothing in between. The bot loses all ten, most after 30 to 40 s |
| 0.6.0 | 619, 173 | all levels: only the opening and the great horde, 40 to 60 s instead of 150 to 215 s (level 10: the boss as well) |
| 0.7.0 | 619, 173 | 1, 2, 6, 8, 9, 10 as in 0.6.0; the four trial levels were complete |
| 0.8.0 | 5025, 4948 | only the specials were missing in the same six |
| 0.9.0 | 2761, 55 | 1, 6, 8, 9, 10 were nearly empty |

So "much too hard and much too short" (0.5.0), "boring, always the same" (0.6.0) and "too few enemies" (0.7.0) do not say much about the design of those versions. What the owner decided since then still stands, but ask again before relying on a decision that came from one of them, above all "the boss only in level 10".

Ideas that were built and then dropped without the owner ever having seen them as intended (look at them with `git show <commit>:scripts/data/level_data.gd`):

| Idea | Where | Today |
|---|---|---|
| Fork: a wall in the middle, enemies on one side, a cage on the other | 0.5.0 to 0.8.0 | gone, only level 2 has a wall like that |
| Narrow: a wall leaves one side open | 0.5.0 to 0.8.0 | gone, `BattleSim` still knows walls |
| Fence with recruits behind it, the owner's own example | 0.5.0 to 0.8.0, intact only in levels 4 and 7 | in no level, `LevelBuilder.pen()` is still there but has no letter |
| A boss with a name in every level, three ways of fighting (`c5ed2af`) | 0.5.0; two of them also in 0.1 to 0.4, which were complete | only the king in level 10 |
| Portals, bells, crystals, altars, rune stones on the march | 0.5.0 to 0.8.0 | in levels 6, 8, 9 and 10, rune stones only in 2 and 10 |

History of the verdicts:
- 0.6.0: "The levels are really boring now. Exactly the same thing happens every time." Answer in 0.7.0: own rules for four trial levels, stars.
- 0.7.0: **"Right direction, but still quite sluggish. Too slow overall. Too few enemies. Nothing to shoot at for longer to get more warriors. In the original game it is a stream of enemies rather than single clumps. The weapons have to get stronger over time to cope with the stream."** Answer in 0.8.0: faster, a stream, prison wagons, nine weapons.
- 0.8.0: no verdict on playing it. A bot measured the owner's reference game instead (`docs/reference_gameplay.md`), and the owner agreed to build 0.9.0 from the five conclusions. While it was being built they added: **enemies shall run at the player at the end, "not like in the old version but like in Top War"**.

- 0.9.0: "No enemies come in level 1", see above. Fixed in 0.9.1, which is otherwise the same.

What is new in 0.9.0:
- **Rows of targets on three lanes** (`LevelBuilder.rows`), one every 20 m, about three seconds. Most are on carts that the squad catches up with slowly (`PACE`), so four to five are in view on average, each for 15 seconds. About half as many enemies at once in return (65 to 120 on average).
- **The arch of the called** (`arch`): first the dead in it have to fall, then every few hits one more warrior steps out, without a limit, but each one takes 10 % more than the one before.
- **Crossing** (level 2): an endless line of prisoners on one road, the stream with weapons on the other.
- **The great prison** (`vault`) at the end of every level but the last. It takes the whole squad, pays floor by floor, and its end is the end of its guards.
- **Enemies run at the squad** once they are closer than `RUSH`, whatever lane it is on, so nobody slips past. Heavy ones stop in front of a squad that stands still and throw bones. Exceptions: whoever is on the harvest wagon's lane attacks the wagon, and in a siege those far off to the side go for the banners.

| Level | Rule | What it is about |
|---|---|---|
| 2 Silent Graves | `CROSSING` | Two roads, prisoners or enemies, only one can be under fire |
| 3 Pumpkin Field | `CHAIN` | The stream is too tough to shoot, pumpkins in it set each other off, later they roll |
| 4 Harvest Road | `ESCORT` | A wagon drives ahead on its own lane and loses cargo when hit |
| 5 Court of Banners | `SIEGE` | The squad stands still, whoever gets past tears down banners |
| 7 Frost Pass | `FLIGHT` | An avalanche follows, the stream piles up behind walls of ice, thick parts hold frozen warriors |

Levels 1, 6, 8, 9 and 10 share `march.gd` and differ in their rows (`ROWS` in `make_levels.gd`). **Get the verdict before giving them rules of their own.** Ideas shown to the owner: 6 hunt a fleeing portal mage, 8 crystals that redirect shots, 9 altars that give and take, 10 the king interferes on the way and uses all rules. Put off for later: choosing one of three gifts after every act.
Known weakness: the stars of level 3 hardly depend on how well one plays (the bot always gets a score around 0.4).

## What the owner has asked for so far
Later wishes override earlier ones.
- Start with one warrior, +1 adds one, more warriors shoot more. Levels on a map, unlocked one after another. Fantasy style, weapon chests, coins, upgrades, sound.
- Enemies run at the player at the end, the way Top War does it. This is the latest wish and replaces "enemies must not follow the player into another lane". From afar they still keep to the stream.
- An enemy that gets through costs a warrior. (Since 0.8.0 a breakthrough of the stream takes only a share of the squad per second, `_pay()`.)
- A new style every few levels, and new things to shoot at. Fences that open under fire and free recruits were the owner's own example.
- The look since 0.5.0 was praised ("really cool"). Keep it.
- 0.5.0 (35 to 60 s per level) was "much too hard and much too short". Wanted: much, much longer, and the boss only in level 10.
- A sense of achievement right at the start of a level.
- 0.6.0 is long and easy, but boring. Do not answer that by simply making it hard or short again.
- For 0.7.0 they chose: own rule per level, winning easy and stars hard, trial levels before all ten.
- For 0.8.0 see the verdict on 0.7.0 above: faster, a stream, long targets that pay warriors, growing weapons.
- For 0.9.0: always four to six targets in view, the arch, the crossing, a great last target, same length as before.
- The owner writes German, so answer in German. They judge by playing on the phone: finish a round of work with an APK and say plainly what was not tested.

## Rules
- Everything in the repository is in English: code, comments, tests, docs, commit messages.
- UI texts: the English original in the code is the translation key, German lives in `locale/de.po`. Wrap formatted texts in `Ui.t()`; plain label and button texts are translated automatically. The tests fail if a translation is missing.
- Stay distinct from "Total Battle": do not copy its look, names, texts or levels (no blue vs. red uniform figures, no light blue +1 walls, no numbered barrels or gates).
- Enemies keep to the stream until they are close, then they run straight at the squad. The boss keeps its lane.
- Things on the track show their state by their parts and figures (bars, runes, warriors in an arch), never by numbers.
- Only use assets with a clear free license. List every asset in `assets/CREDITS.md`.
- Game logic (`scripts/sim`) knows no nodes. The view (`scripts/view`) only reads state and `events`.
- One project for Linux and Android: same code, same scenes, same renderer. Use platform checks (`OS.has_feature("mobile")`) only for the sensor and the screen cutout.

Current design, open to change if it makes the game better: about 2 to 3 minutes per level, a new place every two levels, the opening without steering (`opening()`), rows of targets on three lanes, a stream that takes 40 to 60 % of the expected firepower, storms in between, the great prison at the end. Weak squads get help (`aid`, reinforcements in `_rescue`), but only while the player steers (`DOZE`): standing still has to lose. Strong squads meet a tougher stream and tougher locks (`_pressure`). Winning is easy, stars are hard: failing the goal of a level costs stars, never the victory; the victory alone opens the next level. `tests/run_tests.gd` checks some of this; change those tests together with the design.

## Where things are
| Path | Content |
|---|---|
| `scripts/sim/battle_sim.gd` | All rules of a battle: 30 ticks per second, seeded. x runs across, z towards the squad (squad at 0, enemies negative). Things to shoot open live in `things` and are handled in `_open()` and `_touch()` |
| `scripts/sim/bot.gd` | Simple player for tests, balancing and screenshots. Teach it every new rule, otherwise its results mean nothing |
| `scripts/data/level_data.gd` | Level format and `might()`, the expected firepower everything scales with |
| `scripts/data/level_builder.gd` | Base of all levels: rows of targets, stream, arches, prison wagons, cages, pumpkins, ice, halts and so on |
| `scripts/data/levels/` | What happens in each level; `march.gd` serves all levels without a rule of their own |
| `tools/make_levels.gd` | Table of all levels, writes `levels/*.tres`. Running it overwrites changes made by hand there |
| `scripts/view/battle.gd` | Draws the battle, effects, HUD, input |
| `scripts/view/thing_view.gd` | Look of carts, cages, arches, the great prison and so on |
| `scripts/view/kit.gd` | Joins simple shapes to one mesh, so that a cart costs few draw calls. Use it for everything built from shapes |
| `scripts/view/rule_view.gd` | Look of wagon, banners, gates and avalanche |
| `scripts/view/stage.gd`, `ambience.gd` | The five places: light, ground, scenery, sky, flying things |
| `scripts/view/crowd_renderer.gd`, `shaders/crowd.gdshader` | Hundreds of figures in one draw call, animation baked into textures |
| `docs/reference_gameplay.md` | What the reference game does differently, with measurements |
| `scripts/ui/`, `scripts/autoload/` | Map, upgrades, settings; save game and audio |

**A row of targets** is a short text such as `"c.x<"`: what comes on the left, middle and right lane (`target()` lists the letters, `.` is nothing), then where the stream is (`<` `|` `>`, `=` storm across the width, `-` none). Leave at least one lane free, because running into something that is still closed costs warriors. `rows()` works on the march and in the waves of a halt.

**Adding a thing to shoot at:** a helper and a letter in `LevelBuilder`, effect in `BattleSim._open()` and `_touch()`, look in `ThingView`, effects for its event in `battle.gd` `_consume()`, sound in `audio.gd`, behaviour in `bot.gd`, a unit test in `_things()`, then use it in the rows of `make_levels.gd`.

**Making a level by hand:** a file in `scripts/data/levels` that extends `LevelBuilder`, an entry in `MADE` in `make_levels.gd` (rule, stars, goal), then run that tool. A new rule goes into `LevelData.Rule`, `BattleSim` (section "Rules of single levels", `score()`), `RuleView`, `bot.gd` and `_rules()` in the tests. State toughness in seconds of expected firepower (`force(d) * secs`) or as `load` of the stream, never as fixed hit points. Enemies walk, so they arrive 14 m before their place on the track; carts reach the squad at their place.

## Developing and testing
- Play: `godot --path .` (drag the mouse, arrow keys or A/D, Esc = pause; with tilt controls the keys simulate the sensor)
- **Check everything: `tools/check.sh`** (logic, UI, Linux build with the bot playing all levels in it, screenshots in `build/shots/`)
- Logic only: `godot --headless --path . -s tests/run_tests.gd` (includes a bot that plays all levels; also expects that standing still loses; `-- rules` skips the bot, `-- levels` runs only the bot, `-- content` only looks at what the levels contain)
- UI only: `xvfb-run -a godot --path . --audio-driver Dummy --resolution 360x780 -s tests/ui_flow.gd`
- Screenshot: `xvfb-run -a godot --path . --audio-driver Dummy --fixed-fps 60 --resolution 720x1560 -s tests/shot.gd -- battle 1 5,20 <folder>` (the folder must exist)
- Difficulty: `godot --headless --path . -s tools/tune.gd -- 1 3` (levels 1 to 3, about ten seconds each; the first line shows targets in view, enemies, squad and firepower against `might()`). Wanted: careful, average and clumsy players win everything, novices most of it, and three stars stay rare for all but the careful

The bot measures difficulty, not fun. It won everything in 0.6.0, which the owner found boring, and nearly everything in 0.5.0, which the owner found far too hard.

Good to know:
- A script error in a `-s` script leaves Godot running idle, so always use `timeout`.
- Test builds have "Unlock all levels" in the settings on the map.
- "Can't load EGL dynamic library": `apt-get install libegl1 libegl-mesa0`.
- The Android emulator is not needed. It rendered the 3D world black, the real phone did not.
- An exported `Packed...Array` property needs a default of the same type, `PackedStringArray()` and not `[]`, otherwise exports lose it.
- After adding files run `godot --headless --path . --import` once, and commit the `.import` and `.uid` files.
- The JSON parse error in the test output is intended (corrupt save test).
- Without a GPU, frame rates in screenshots say nothing about the phone.

## Building
- Setup: `tools/setup_export.sh` installs Godot, the export templates and the export paths (expects a JDK and the Android SDK in `/opt/android-sdk`)
- Presets: `Linux`, `Phone` (Android arm64), `Emulator` (Android x86_64)
- **Always build with `tools/build.sh Phone` or `tools/build.sh Linux`.** It clears the cache of converted levels (Godot reuses them even if the script behind them has changed) and runs the tests inside the finished package. Never hand out an APK that has not passed this
- Raise the version for every APK handed out: `config/version` in `project.godot`, `version/name` and `version/code` in `export_presets.cfg`
- Regenerate levels: `godot --headless --path . -s tools/make_levels.gd`
- Rebake figures and props: `godot --headless --path . -s tools/bake_crowd.gd -- <folder with unpacked KayKit repos>` (packs are on GitHub, see `assets/CREDITS.md`)
- Regenerate surface textures (`detail_*.png`, `noise.png`): `python3 tools/make_textures.py`; music and generated sounds: `python3 tools/make_audio.py`

APKs are signed with `tools/debug.keystore`, a debug-only key (password `android`) so that test APKs can be installed over each other. Never use it for the Play Store.

## Loose ends
- Before a release: check the name "NoWarr" for trademark conflicts, create a real signing key.
- Unused since the last rebuilds: `boss_mage` and the props `b_arch_gate`, `b_fence_gate`, `b_plaque`, `b_shrine` in `assets/baked/`.
- Older commit messages are in German, new ones are in English.
