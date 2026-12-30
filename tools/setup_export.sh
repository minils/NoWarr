#!/bin/bash
# Installs Godot 4.8 with export templates for Android and Linux and writes the export paths. Safe to rerun.
set -e
REPO=$(cd "$(dirname "$0")/.." && pwd)
V=4.8-stable
T=$HOME/.local/share/godot/export_templates/4.8.stable
BASE=https://github.com/godotengine/godot/releases/download/$V
if [ ! -f "$T/linux_debug.x86_64" ] || ! command -v godot >/dev/null; then
  D=$(mktemp -d)
  ( cd "$D"
    curl -fsSLO $BASE/SHA512-SUMS.txt
    curl -fsSLO $BASE/Godot_v${V}_linux.x86_64.zip
    curl -fsSLO $BASE/Godot_v${V}_export_templates.tpz
    sha512sum -c --ignore-missing --quiet SHA512-SUMS.txt )
  mkdir -p /opt/godot "$T"
  unzip -qo "$D"/Godot_*x86_64.zip -d /opt/godot
  ln -sf /opt/godot/Godot_v${V}_linux.x86_64 /usr/local/bin/godot
  unzip -qjo "$D"/Godot_*templates.tpz 'templates/android_*.apk' 'templates/linux_*.x86_64' templates/version.txt -d "$T"
  rm -rf "$D"
fi
if [ -d /opt/android-sdk ]; then
  for P in "build-tools;36.1.0" "platforms;android-36"; do
    [ -d "/opt/android-sdk/${P/;//}" ] || /opt/android-sdk/cmdline-tools/latest/bin/sdkmanager --install "$P" >/dev/null
  done
fi
mkdir -p "$HOME/.config/godot"
cat > "$HOME/.config/godot/editor_settings-4.8.tres" <<S
[gd_resource type="EditorSettings" format=3]

[resource]
export/android/java_sdk_path = "$(dirname "$(dirname "$(readlink -f "$(command -v javac)")")")"
export/android/android_sdk_path = "/opt/android-sdk"
export/android/debug_keystore = "$REPO/tools/debug.keystore"
export/android/debug_keystore_user = "androiddebugkey"
export/android/debug_keystore_pass = "android"
export/android/shutdown_adb_on_exit = false
S
