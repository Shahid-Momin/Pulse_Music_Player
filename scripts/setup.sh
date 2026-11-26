#!/usr/bin/env bash
# One-time setup: generates the Android platform project around this source,
# adds the INTERNET permission, then fetches packages.
#
# Usage (from anywhere):  bash scripts/setup.sh
set -euo pipefail

cd "$(dirname "$0")/.."

command -v flutter >/dev/null || { echo "Flutter SDK not found on PATH"; exit 1; }

# `flutter create .` must not touch our sources, so stash them first.
BACKUP="$(mktemp -d)"
cp -R lib test pubspec.yaml analysis_options.yaml README.md "$BACKUP"/

flutter create --project-name pulse_music_player --org in.microintegrated \
  --platforms=android --no-pub .

# Restore our files over whatever `flutter create` generated.
rm -rf lib test
cp -R "$BACKUP"/lib "$BACKUP"/test .
cp "$BACKUP"/pubspec.yaml "$BACKUP"/analysis_options.yaml "$BACKUP"/README.md .
rm -rf "$BACKUP"

MANIFEST=android/app/src/main/AndroidManifest.xml
if ! grep -q "android.permission.INTERNET" "$MANIFEST"; then
  sed -i '0,/<manifest[^>]*>/s//&\n    <uses-permission android:name="android.permission.INTERNET"\/>/' "$MANIFEST"
  echo "Added INTERNET permission to $MANIFEST"
fi

# Friendly app name on the launcher.
sed -i 's/android:label="[^"]*"/android:label="Pulse"/' "$MANIFEST"

flutter pub get
echo
echo "Setup complete. Next: flutter analyze && flutter test && flutter run"
