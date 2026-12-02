#!/bin/zsh
# Builds everything: Python env, Swift helpers, and Arabica.app (menu bar app).
#
# Arabica.app is signed with a self-signed "Arabica Local Signing" certificate
# that is created once on this Mac. macOS keys the Screen & System Audio
# Recording permission to the signature, so a stable certificate means you only
# grant the permission once, not after every rebuild.
set -euo pipefail
cd "${0:A:h}"
ROOT="$PWD"

echo "• Python environment"
uv sync -q

echo "• Swift helpers"
mkdir -p bin
swiftc -O -o bin/sysaudio capture/SystemAudioCapture.swift
swiftc -O -o bin/arabica-overlay capture/CaptionOverlay.swift

# ---------------------------------------------------------------- signing --
SIGN_DIR="$HOME/Library/Application Support/Arabica/signing"
KC="$SIGN_DIR/arabica-signing.keychain-db"

ensure_identity() {
  [[ -f "$KC" && -f "$SIGN_DIR/sha1" && -f "$SIGN_DIR/password" ]] && return 0
  echo "  creating local signing certificate (one time)"
  mkdir -p "$SIGN_DIR"; chmod 700 "$SIGN_DIR"
  local tmp; tmp=$(mktemp -d)
  cat > "$tmp/cfg" <<'CFG'
[req]
distinguished_name=dn
x509_extensions=ext
prompt=no
[dn]
CN=Arabica Local Signing
[ext]
basicConstraints=critical,CA:false
keyUsage=critical,digitalSignature
extendedKeyUsage=critical,codeSigning
CFG
  openssl req -x509 -newkey rsa:2048 -nodes -days 3650 -config "$tmp/cfg" \
      -keyout "$tmp/key.pem" -out "$tmp/cert.pem" 2>/dev/null
  local pw; pw=$(openssl rand -hex 16)
  openssl pkcs12 -export -legacy -inkey "$tmp/key.pem" -in "$tmp/cert.pem" \
      -out "$tmp/id.p12" -passout "pass:$pw" 2>/dev/null \
    || openssl pkcs12 -export -inkey "$tmp/key.pem" -in "$tmp/cert.pem" \
      -out "$tmp/id.p12" -passout "pass:$pw"
  rm -f "$KC"
  security create-keychain -p "$pw" "$KC"
  security set-keychain-settings "$KC"            # never auto-lock
  security unlock-keychain -p "$pw" "$KC"
  security import "$tmp/id.p12" -k "$KC" -P "$pw" -T /usr/bin/codesign >/dev/null
  security set-key-partition-list -S apple-tool:,apple: -s -k "$pw" "$KC" >/dev/null
  openssl x509 -in "$tmp/cert.pem" -noout -fingerprint -sha1 | sed 's/.*=//; s/://g' > "$SIGN_DIR/sha1"
  print -r -- "$pw" > "$SIGN_DIR/password"; chmod 600 "$SIGN_DIR/password"
  rm -rf "$tmp"
}

sign_app() {
  if ensure_identity; then
    local orig; orig=("${(@f)$(security list-keychains -d user | sed 's/^ *"//; s/"$//')}")
    security unlock-keychain -p "$(<"$SIGN_DIR/password")" "$KC"
    security list-keychains -d user -s "${orig[@]}" "$KC"
    if codesign --force --sign "$(<"$SIGN_DIR/sha1")" "$1" 2>/dev/null; then
      security list-keychains -d user -s "${orig[@]}"
      echo "  signed with Arabica Local Signing (permission survives rebuilds)"
      return 0
    fi
    security list-keychains -d user -s "${orig[@]}"
  fi
  codesign --force --sign - "$1" >/dev/null 2>&1
  echo "  ⚠ ad-hoc signed: macOS will ask for Screen & System Audio Recording again"
}

# ------------------------------------------------------------------- app --
echo "• Arabica.app"
APP="$ROOT/Arabica.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
swiftc -O -o "$APP/Contents/MacOS/Arabica" capture/app/*.swift

# Icon + in-app logo, rendered from assets/logo.svg
ICON_TMP=$(mktemp -d)
swift scripts/render_svg.swift assets/logo.svg "$ICON_TMP/logo.svg.png" 1024 2>/dev/null || true
if [[ -f "$ICON_TMP/logo.svg.png" ]]; then
  cp "$ICON_TMP/logo.svg.png" "$APP/Contents/Resources/logo.png"
  ISET="$ICON_TMP/AppIcon.iconset"; mkdir -p "$ISET"
  for s in 16 32 128 256 512; do
    sips -z $s $s "$ICON_TMP/logo.svg.png" --out "$ISET/icon_${s}x${s}.png" >/dev/null
    sips -z $((s*2)) $((s*2)) "$ICON_TMP/logo.svg.png" --out "$ISET/icon_${s}x${s}@2x.png" >/dev/null
  done
  iconutil -c icns "$ISET" -o "$APP/Contents/Resources/AppIcon.icns"
fi
rm -rf "$ICON_TMP"

cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key><string>Arabica</string>
  <key>CFBundleDisplayName</key><string>Arabica</string>
  <key>CFBundleIdentifier</key><string>local.arabica.menubar</string>
  <key>CFBundleExecutable</key><string>Arabica</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>0.3</string>
  <key>CFBundleVersion</key><string>3</string>
  <key>LSMinimumSystemVersion</key><string>14.0</string>
  <key>LSUIElement</key><true/>
  <key>NSScreenCaptureUsageDescription</key><string>Arabica listens to system audio to create live captions.</string>
  <key>NSAudioCaptureUsageDescription</key><string>Arabica listens to system audio to create live captions.</string>
  <key>NSMicrophoneUsageDescription</key><string>Arabica can listen to a microphone to create live captions.</string>
  <key>ArabicaProjectRoot</key><string>$ROOT</string>
</dict>
</plist>
PLIST

sign_app "$APP"
echo "Done → open Arabica.app   (or drag it to /Applications; keep this folder, the app uses it)"
