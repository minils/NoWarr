#!/bin/bash
# Prüft das Spiel vollständig unter Linux, ohne Android: Logik, Bedienung, Linux-Build, Bilder.
cd "$(dirname "$0")/.." || exit 1
L=$(mktemp -d); trap 'rm -rf "$L"' EXIT
mkdir -p build/bilder
ES=(--audio-driver Dummy --rendering-driver opengl3_es)      # gleiche Grafikschnittstelle wie auf dem Handy
X=(xvfb-run -a -s "-screen 0 1000x1700x24")
godot --headless --path . --import >"$L/import" 2>&1
timeout 180 godot --headless --path . -s tests/run_tests.gd >"$L/logik" 2>&1 & P1=$!
timeout 120 "${X[@]}" godot --path . "${ES[@]}" --resolution 360x780 -s tests/ui_flow.gd >"$L/bedienung" 2>&1 & P2=$!
( godot --headless --path . --export-debug Linux build/NoWarr.x86_64 &&
  timeout 90 "${X[@]}" build/NoWarr.x86_64 "${ES[@]}" --resolution 360x780 --quit-after 60 ) >"$L/linux-build" 2>&1 & P3=$!
( timeout 120 "${X[@]}" godot --path . "${ES[@]}" --resolution 540x1170 -s tests/shot.gd -- map 3 0 build/bilder &&
  timeout 120 "${X[@]}" godot --path . "${ES[@]}" --resolution 540x1170 -s tests/shot.gd -- battle 3 20,60 build/bilder ) >"$L/bilder" 2>&1 & P4=$!
rc=0
result() {   # Name, Exit-Code
  if [ "$2" -ne 0 ] || grep -qE 'SCRIPT ERROR|SHADER ERROR|Parse Error|linking failed|FEHLER' "$L/$1"; then
    rc=1; echo "FEHLER  $1 (Code $2)"; grep -E -A3 'ERROR|FEHLER' "$L/$1" | head -20
  else echo "ok      $1"; fi
}
result import 0
wait $P1; result logik $?
wait $P2; result bedienung $?
wait $P3; result linux-build $?
wait $P4; result bilder $?
grep -hE 'Prüfungen' "$L/logik"
exit $rc
