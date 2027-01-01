#!/usr/bin/env bash
# Executed on a GitHub-hosted Linux runner. No paid tool or secret needed.
set -euo pipefail
PROJECT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUTPUT="${1:-$PROJECT/build}"
VERSION="4.4.1"
RELEASE="$VERSION-stable"
WORK="${RUNNER_TEMP:-/tmp}/lifemoney-godot-$VERSION"
mkdir -p "$WORK" "$OUTPUT"
OUTPUT="$(cd "$OUTPUT" && pwd)"
URL="https://github.com/godotengine/godot/releases/download/$RELEASE"
EDITOR="$WORK/Godot_v${RELEASE}_linux.x86_64"
if [ ! -x "$EDITOR" ]; then
  curl -fL --retry 3 "$URL/Godot_v${RELEASE}_linux.x86_64.zip" -o "$WORK/godot.zip"
  unzip -oq "$WORK/godot.zip" -d "$WORK"
  chmod +x "$EDITOR"
fi
TEMPLATES="${XDG_DATA_HOME:-$HOME/.local/share}/godot/export_templates/$VERSION.stable"
mkdir -p "$TEMPLATES"
if [ ! -f "$TEMPLATES/android_debug.apk" ]; then
  curl -fL --retry 3 "$URL/Godot_v${RELEASE}_export_templates.tpz" -o "$WORK/templates.tpz"
  unzip -oq "$WORK/templates.tpz" -d "$WORK/template-extract"
  cp -a "$WORK/template-extract/templates/." "$TEMPLATES/"
fi
SDK="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-}}"
: "${SDK:?Android SDK absent sur le runner}"
: "${JAVA_HOME:?Java 17 absent sur le runner}"
# Build-tools and platform-tools should already exist on Actions; install the required pinned version.
SDKMANAGER="$(command -v sdkmanager || true)"
if [ -z "$SDKMANAGER" ]; then
  SDKMANAGER="$SDK/cmdline-tools/latest/bin/sdkmanager"
fi
yes | "$SDKMANAGER" --sdk_root="$SDK" --licenses >/dev/null || true
"$SDKMANAGER" --sdk_root="$SDK" "platform-tools" "platforms;android-34" "build-tools;34.0.0"
mkdir -p "$HOME/.android"
KEY="$HOME/.android/lifemoney-debug.keystore"
if [ ! -f "$KEY" ]; then
  keytool -genkeypair -keystore "$KEY" -alias androiddebugkey -keyalg RSA -keysize 2048 -validity 10000 -storepass android -keypass android -dname "CN=LIFE MONEY Debug,O=Local Test,C=FR"
fi
CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}/godot"
mkdir -p "$CONFIG"
cat > "$CONFIG/editor_settings-4.4.tres" <<SETTINGS
[gd_resource type="EditorSettings" format=3]

[resource]
export/android/android_sdk_path = "$SDK"
export/android/java_sdk_path = "$JAVA_HOME"
export/android/debug_keystore = "$KEY"
export/android/debug_keystore_user = "androiddebugkey"
export/android/debug_keystore_pass = "android"
SETTINGS
export GODOT_ANDROID_KEYSTORE_DEBUG_PATH="$KEY"
export GODOT_ANDROID_KEYSTORE_DEBUG_USER="androiddebugkey"
export GODOT_ANDROID_KEYSTORE_DEBUG_PASSWORD="android"
"$EDITOR" --headless --path "$PROJECT" --editor --import 2>&1 | tee "$OUTPUT/import.log"
if grep -E 'SCRIPT ERROR:|Parse Error:|Failed to load script' "$OUTPUT/import.log"; then
  echo "Erreur GDScript dans le projet. Consultez import.log." >&2
  exit 1
fi
mkdir -p "$WORK/check-data"
XDG_DATA_HOME="$WORK/check-data" "$EDITOR" --headless --path "$PROJECT" --script res://tools/check_fleet.gd 2>&1 | tee "$OUTPUT/fleet-test.log"
grep -q "FLEET_TESTS_OK" "$OUTPUT/fleet-test.log"
mkdir -p "$WORK/smoke-data"
XDG_DATA_HOME="$WORK/smoke-data" "$EDITOR" --headless --path "$PROJECT" --quit-after 120 2>&1 | tee "$OUTPUT/smoke-test.log"
if grep -E "SCRIPT ERROR:|Parse Error:|Failed to load script" "$OUTPUT/smoke-test.log"; then
  echo "Erreur détectée au démarrage du jeu." >&2
  exit 1
fi
"$EDITOR" --headless --path "$PROJECT" --export-debug Android "$OUTPUT/LIFE_MONEY.apk" 2>&1 | tee "$OUTPUT/android.log"
test -s "$OUTPUT/LIFE_MONEY.apk"
"$SDK/build-tools/34.0.0/apksigner" verify "$OUTPUT/LIFE_MONEY.apk"
echo "APK Android signée : $OUTPUT/LIFE_MONEY.apk"
