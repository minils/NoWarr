#!/bin/bash
# Checks the whole game on Linux, without Android: logic, user interface, Linux build, screenshots.
cd "$(dirname "$0")/.." || exit 1
L=$(mktemp -d); trap 'rm -rf "$L"' EXIT
mkdir -p build/shots
ES=(--audio-driver Dummy --rendering-driver opengl3_es)      # same graphics API as on the phone
X=(xvfb-run -a -s "-screen 0 1000x1700x24")
godot --headless --path . --import >"$L/import" 2>&1
timeout 60 godot --headless --path . -s tests/run_tests.gd -- rules >"$L/logic" 2>&1 & P1=$!
timeout 180 godot --headless --path . -s tests/run_tests.gd -- levels >"$L/levels" 2>&1 & P5=$!
timeout 120 "${X[@]}" godot --path . "${ES[@]}" --resolution 360x780 -s tests/ui_flow.gd >"$L/ui" 2>&1 & P2=$!
( godot --headless --path . --export-debug Linux build/NoWarr.x86_64 &&
  timeout 90 "${X[@]}" build/NoWarr.x86_64 "${ES[@]}" --resolution 360x780 --quit-after 60 ) >"$L/linux-build" 2>&1 & P3=$!
( timeout 120 "${X[@]}" godot --path . "${ES[@]}" --fixed-fps 60 --resolution 540x1170 -s tests/shot.gd -- map 3 0,-1 build/shots &&
  timeout 120 "${X[@]}" godot --path . "${ES[@]}" --fixed-fps 60 --resolution 540x1170 -s tests/shot.gd -- battle 3 20,60 build/shots ) >"$L/screenshots" 2>&1 & P4=$!
rc=0
result() {   # name, exit code
  if [ "$2" -ne 0 ] || grep -qE 'SCRIPT ERROR|SHADER ERROR|Parse Error|linking failed|^FAIL' "$L/$1"; then
    rc=1; echo "FAIL  $1 (code $2)"; grep -E -A3 'ERROR|FAIL' "$L/$1" | head -20
  else echo "ok    $1"; fi
}
result import 0
wait $P1; result logic $?
wait $P5; result levels $?
wait $P2; result ui $?
wait $P3; result linux-build $?
wait $P4; result screenshots $?
grep -hE 'checks,' "$L/logic" "$L/levels"
exit $rc
