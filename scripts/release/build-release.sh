#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/../.." && pwd)"
OUT_DIR="${1:-$ROOT_DIR/dist}"
BINARY_NAME="YoutubePlaylistDownloaderApp"
APP_NAME="YoutubePlaylistDownloader"
APP_BUNDLE_NAME="$APP_NAME.app"
APP_BUNDLE_PATH="$OUT_DIR/$APP_BUNDLE_NAME"
ZIP_PATH="$OUT_DIR/$APP_NAME-macos.zip"
LEGACY_BINARY_PATH="$OUT_DIR/$BINARY_NAME"
LEGACY_ZIP_PATH="$OUT_DIR/$BINARY_NAME-macos.zip"
BUNDLE_IDENTIFIER="${BUNDLE_IDENTIFIER:-com.youtubeplaylistdownloader.app}"
VERSION="${VERSION:-1.0.0}"
BUILD_NUMBER="${BUILD_NUMBER:-1}"

mkdir -p "$OUT_DIR"

pushd "$ROOT_DIR" >/dev/null
swift build -c release --product "$BINARY_NAME"

rm -f "$LEGACY_BINARY_PATH" "$LEGACY_ZIP_PATH"
rm -rf "$APP_BUNDLE_PATH"
mkdir -p "$APP_BUNDLE_PATH/Contents/MacOS" "$APP_BUNDLE_PATH/Contents/Resources"

cp ".build/release/$BINARY_NAME" "$APP_BUNDLE_PATH/Contents/MacOS/$BINARY_NAME"
chmod +x "$APP_BUNDLE_PATH/Contents/MacOS/$BINARY_NAME"

cat >"$APP_BUNDLE_PATH/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleDevelopmentRegion</key>
  <string>en</string>
  <key>CFBundleExecutable</key>
  <string>$BINARY_NAME</string>
  <key>CFBundleIdentifier</key>
  <string>$BUNDLE_IDENTIFIER</string>
  <key>CFBundleInfoDictionaryVersion</key>
  <string>6.0</string>
  <key>CFBundleName</key>
  <string>$APP_NAME</string>
  <key>CFBundlePackageType</key>
  <string>APPL</string>
  <key>CFBundleShortVersionString</key>
  <string>$VERSION</string>
  <key>CFBundleVersion</key>
  <string>$BUILD_NUMBER</string>
  <key>LSMinimumSystemVersion</key>
  <string>14.0</string>
  <key>NSHighResolutionCapable</key>
  <true/>
  <key>NSPrincipalClass</key>
  <string>NSApplication</string>
</dict>
</plist>
EOF

ditto --norsrc -c -k --keepParent "$APP_BUNDLE_PATH" "$ZIP_PATH"
popd >/dev/null

echo "Release app bundle created at: $APP_BUNDLE_PATH"
echo "Release archive created at: $ZIP_PATH"
