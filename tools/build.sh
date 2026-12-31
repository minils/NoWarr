#!/bin/bash
# Builds the game and checks what is really inside the package: tools/build.sh <Linux|Phone>
# Tests that run in the project cannot see what the export loses on the way. "quick" as second argument skips the bot.
cd "$(dirname "$0")/.." || exit 1
case $1 in Linux) F=build/NoWarr.x86_64;; Phone) F=build/NoWarr.apk;; *) echo "tools/build.sh <Linux|Phone> [quick]"; exit 2;; esac
rm -rf .godot/exported "$F"        # Godot reuses converted levels even if the script behind them has changed
godot --headless --path . --export-debug "$1" "$F" || exit 1
[ -s "$F" ] || { echo "FAIL: nothing was built"; exit 1; }
D=$(mktemp -d); trap 'rm -rf "$D"' EXIT
if [ "$1" = Phone ]; then
  # An APK holds the game as plain files
  unzip -q "$F" 'assets/*' -d "$D" || exit 1
  G=(--path "$D/assets")
else G=(--main-pack "$F"); fi
P=levels; [ "$2" = quick ] && P=content
timeout 170 godot --headless "${G[@]}" -s "$PWD/tests/run_tests.gd" -- $P
