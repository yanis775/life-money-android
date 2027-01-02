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
python3 "$PROJECT/tools/generate_textures.py" | tee "$OUTPUT/materials.log"
python3 "$PROJECT/tools/v2_assets.py" | tee -a "$OUTPUT/materials.log"
cp -R "$PROJECT/../Unity" "$OUTPUT/Unity"
python3 "$PROJECT/tools/unity_mesh.py" "$PROJECT/people/player.glb" "$OUTPUT/Unity/Assets" | tee -a "$OUTPUT/materials.log"
test "$(grep -c ATLAS_OK "$OUTPUT/materials.log")" -eq 2
test "$(grep -c PERSON_OK "$OUTPUT/materials.log")" -eq 3
grep -q MOCAP_OK "$OUTPUT/materials.log"
grep -q HDR_OK "$OUTPUT/materials.log"
grep -q MEADOW_OK "$OUTPUT/materials.log"
test "$(grep -c SCAN_OK "$OUTPUT/materials.log")" -eq 6
LIBGL_ALWAYS_SOFTWARE=1 timeout 650s xvfb-run -a "$EDITOR" --rendering-method gl_compatibility --audio-driver Dummy --path "$PROJECT" --editor --import 2>&1 | tee "$OUTPUT/import.log"
if grep -E 'SCRIPT ERROR:|Parse Error:|Failed to load script' "$OUTPUT/import.log"; then
  echo "Erreur GDScript dans le projet. Consultez import.log." >&2
  exit 1
fi
mkdir -p "$WORK/world-data"
XDG_DATA_HOME="$WORK/world-data" LIBGL_ALWAYS_SOFTWARE=1 timeout 180s xvfb-run -a "$EDITOR" --rendering-method gl_compatibility --audio-driver Dummy --path "$PROJECT" --script res://tools/export_city.gd -- "$OUTPUT/Unity/Assets/RivageData" 2>&1 | tee "$OUTPUT/world.log"
grep -q "RIVAGE_SETS 106" "$OUTPUT/world.log"
if grep -Ei "SCRIPT ERROR|Parse Error|shader compilation failed|SHADER ERROR" "$OUTPUT/world.log"; then exit 1; fi
python3 "$PROJECT/tools/validate_city.py" "$OUTPUT/Unity/Assets" | tee -a "$OUTPUT/world.log"
mkdir -p "$WORK/check-data"
XDG_DATA_HOME="$WORK/check-data" "$EDITOR" --headless --path "$PROJECT" --script res://tools/check_fleet.gd 2>&1 | tee "$OUTPUT/fleet-test.log"
grep -q "FLEET_TESTS_OK" "$OUTPUT/fleet-test.log"
mkdir -p "$WORK/smoke-data"
XDG_DATA_HOME="$WORK/smoke-data" timeout 60s "$EDITOR" --headless --path "$PROJECT" --script res://tools/check_city.gd 2>&1 | tee "$OUTPUT/city-test.log"
grep -q "PROPORTIONS_OK" "$OUTPUT/city-test.log"
grep -q "CAST_OK" "$OUTPUT/city-test.log"
grep -q "VERTICAL_OK" "$OUTPUT/city-test.log"
grep -q "STEERING_OK" "$OUTPUT/city-test.log"
grep -q "TOUCH_OK" "$OUTPUT/city-test.log"
grep -q "TASKS_OK" "$OUTPUT/city-test.log"
grep -q "TURF_OK" "$OUTPUT/city-test.log"
grep -q "VIEW_OK" "$OUTPUT/city-test.log"
grep -q "MOTION_OK" "$OUTPUT/city-test.log"
grep -q "ORBIT_OK" "$OUTPUT/city-test.log"
grep -q "UNDERGROUND_OK" "$OUTPUT/city-test.log"
grep -q "DUPLEX_OK" "$OUTPUT/city-test.log"
grep -q "REALISM_OK" "$OUTPUT/city-test.log"
grep -q "CITY_TESTS_OK" "$OUTPUT/city-test.log"
if grep -E "SCRIPT ERROR:|Parse Error:|Failed to load script" "$OUTPUT/city-test.log"; then
  echo "Erreur détectée au démarrage du jeu." >&2
  exit 1
fi
# Verify actual shader compilation with a virtual display and software Vulkan
# where the hosted runner has Mesa's lavapipe ICD. The device test remains separate.
if command -v xvfb-run >/dev/null && ls /usr/share/vulkan/icd.d/lvp_icd* >/dev/null 2>&1; then
  set +e
  mkdir -p "$WORK/render-data"
  VK_ICD_FILENAMES="$(find /usr/share/vulkan/icd.d -name 'lvp_icd*' -print -quit)" XDG_DATA_HOME="$WORK/render-data" LIBGL_ALWAYS_SOFTWARE=1 timeout 520s xvfb-run -a "$EDITOR" --path "$PROJECT" --rendering-method mobile --rendering-driver vulkan --audio-driver Dummy --resolution 640x360 --script res://tools/check_city.gd -- capture "$OUTPUT/city-preview.png" > "$OUTPUT/visual-test.log" 2>&1
  render_status=$?
  set -e
  if grep -Ei "SHADER ERROR|Shader compilation failed|SCRIPT ERROR|Parse Error" "$OUTPUT/visual-test.log"; then
    echo "Erreur de rendu détectée." >&2
    exit 1
  fi
  if [ "$render_status" -eq 0 ] && grep -q UHD_OK "$OUTPUT/visual-test.log"; then
    echo "GPU_RENDER_SMOKE_OK"
  else
    tail -50 "$OUTPUT/visual-test.log"; exit 1
  fi
  tail -30 "$OUTPUT/visual-test.log"
else
  echo "Vulkan required for UHD validation"; exit 1
fi

"$EDITOR" --headless --path "$PROJECT" --export-debug Android "$OUTPUT/LIFE_MONEY.apk" 2>&1 | tee "$OUTPUT/android.log"
test -s "$OUTPUT/LIFE_MONEY.apk"
"$SDK/build-tools/34.0.0/apksigner" verify "$OUTPUT/LIFE_MONEY.apk"
echo "APK Android signée : $OUTPUT/LIFE_MONEY.apk"
