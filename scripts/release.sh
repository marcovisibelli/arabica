#!/bin/zsh
# Packages a self-contained Arabica.app for GitHub Releases:
#   dist/Arabica-macOS-arm64.zip
#
# The app bundles the Swift helpers, the Python engine source and a copy of uv.
# On first start it installs Python + dependencies into
# ~/Library/Application Support/Arabica (about 1 GB) and downloads the Whisper
# model (about 3 GB) into ~/.cache/huggingface.
#
#   ./scripts/release.sh 0.3.0
set -euo pipefail
cd "${0:A:h}/.."
VERSION="${1:?usage: scripts/release.sh <version>}"
OUT="dist"
APP="$OUT/Arabica.app"
UV_BIN="$(command -v uv)"

rm -rf "$OUT"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources/bin" "$APP/Contents/Resources/engine"

echo "• compiling (arm64)"
swiftc -O -target arm64-apple-macos14.0 -o "$APP/Contents/MacOS/Arabica" \
  capture/app/*.swift
swiftc -O -target arm64-apple-macos14.0 -o "$APP/Contents/Resources/bin/sysaudio" capture/SystemAudioCapture.swift
swiftc -O -target arm64-apple-macos14.0 -o "$APP/Contents/Resources/bin/arabica-overlay" capture/CaptionOverlay.swift
cp "$UV_BIN" "$APP/Contents/Resources/bin/uv"

echo "• engine"
mkdir -p "$APP/Contents/Resources/engine/arabica"
cp arabica/*.py "$APP/Contents/Resources/engine/arabica/"
cp pyproject.toml uv.lock "$APP/Contents/Resources/engine/"

echo "• icon"
TMP=$(mktemp -d)
swift scripts/render_svg.swift assets/logo.svg "$TMP/logo.png" 1024
cp "$TMP/logo.png" "$APP/Contents/Resources/logo.png"
ISET="$TMP/AppIcon.iconset"; mkdir -p "$ISET"
for s in 16 32 128 256 512; do
  sips -z $s $s "$TMP/logo.png" --out "$ISET/icon_${s}x${s}.png" >/dev/null
  sips -z $((s*2)) $((s*2)) "$TMP/logo.png" --out "$ISET/icon_${s}x${s}@2x.png" >/dev/null
done
iconutil -c icns "$ISET" -o "$APP/Contents/Resources/AppIcon.icns"
rm -rf "$TMP"

cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key><string>Arabica</string>
  <key>CFBundleDisplayName</key><string>Arabica</string>
  <key>CFBundleIdentifier</key><string>io.github.marcovisibelli.arabica</string>
  <key>CFBundleExecutable</key><string>Arabica</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>$VERSION</string>
  <key>CFBundleVersion</key><string>$VERSION</string>
  <key>LSMinimumSystemVersion</key><string>14.2</string>
  <key>LSArchitecturePriority</key><array><string>arm64</string></array>
  <key>LSUIElement</key><true/>
  <key>NSHumanReadableCopyright</key><string>GPL-2.0 · github.com/marcovisibelli/arabica</string>
  <key>NSScreenCaptureUsageDescription</key><string>Arabica listens to system audio to create live captions.</string>
  <key>NSAudioCaptureUsageDescription</key><string>Arabica listens to system audio to create live captions.</string>
  <key>NSMicrophoneUsageDescription</key><string>Arabica can listen to a microphone to create live captions.</string>
</dict>
</plist>
PLIST

echo "• signing (ad-hoc)"
for f in "$APP/Contents/Resources/bin/"*; do codesign --force --sign - "$f"; done
codesign --force --sign - "$APP"
codesign --verify --deep --strict "$APP"

echo "• zip"
ZIP="$OUT/Arabica-macOS-arm64.zip"   # stable name: releases/latest/download/Arabica-macOS-arm64.zip
ditto -c -k --keepParent "$APP" "$ZIP"
shasum -a 256 "$ZIP" | tee "$ZIP.sha256"
du -h "$ZIP" | cut -f1
