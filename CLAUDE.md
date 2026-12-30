# NoWarr

Crowd-Shooter für Android, Godot 4.8 (GDScript, Renderer Compatibility). Oberfläche und Kommentare auf Deutsch.

## Regeln
- Eigenständigkeit: keine Gestaltung, Namen, Texte oder Level aus „Total Battle“ übernehmen (keine blau-roten Einheitsfiguren, hellblauen +1-Wände, Zahlenfässer).
- Nur Assets mit klarer freier Lizenz. Jedes Asset in `assets/CREDITS.md` eintragen.
- Spiellogik (`scripts/sim`) kennt keine Nodes. Die Darstellung (`scripts/view`) liest nur Zustand und `events`.

## Entwickeln und Testen
Ein Projekt für Linux und Android: gleicher Code, gleiche Szenen, gleicher Renderer. Entwickelt und geprüft wird unter Linux, der Android-Emulator ist nicht nötig.
Plattformabfragen (`OS.has_feature("mobile")`) nur für Sensor und Bildschirmrand verwenden.

- Spielen: `godot --path .` (Maus ziehen, Pfeiltasten oder A/D, Esc = Pause; bei „Kippen“ simulieren die Tasten den Sensor)
- **Alles prüfen: `tools/check.sh`** (Logik, Bedienung, Linux-Build, Bilder in `build/bilder/`)
- Linux-Build: `godot --headless --path . --export-debug Linux build/NoWarr.x86_64`

## Befehle
- Import: `godot --headless --path . --import`
- Tests: `godot --headless --path . -s tests/run_tests.gd` (inkl. Bot, der alle Level durchspielt)
- Bedientest mit Touch: `xvfb-run -a godot --path . --audio-driver Dummy --resolution 360x780 -s tests/ui_flow.gd`
- Bild: `xvfb-run -a godot --path . --audio-driver Dummy --resolution 720x1560 -s tests/shot.gd -- battle 1 5,20 <ordner>`
- APK: `godot --headless --path . --export-debug Handy build/NoWarr.apk` (arm64), Preset `Emulator` für x86_64
- Level neu schreiben: `godot --headless --path . -s tools/make_levels.gd`
- Figuren neu backen: `godot --headless --path . -s tools/bake_crowd.gd -- <ordner mit entpackten KayKit-Repos>`

Godot, Export-Vorlagen und Export-Pfade richtet `tools/setup_export.sh` ein (Android-SDK unter `/opt/android-sdk` vorausgesetzt).
Signiert wird mit `tools/debug.keystore`. Das ist ein reiner Debug-Schlüssel (Passwort `android`), damit sich Test-APKs überinstallieren lassen. Nie für den Play Store verwenden.
