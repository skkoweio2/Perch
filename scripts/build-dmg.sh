#!/usr/bin/env bash
# Build a distributable Perch.dmg from the current source.
# Usage: scripts/build-dmg.sh
#
# Output: build/Perch.dmg
#
# This produces an UNSIGNED DMG for local testing. For production distribution
# you must sign and notarize — see scripts/notarize-notes.md.

set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

APP_NAME="Perch"
BUILD_DIR="$ROOT/build"
DERIVED="$BUILD_DIR/DerivedData"
STAGING="$BUILD_DIR/dmg-staging"
DMG_PATH="$BUILD_DIR/$APP_NAME.dmg"
CONFIGURATION="${CONFIGURATION:-Release}"

echo "▸ Cleaning build directory…"
rm -rf "$BUILD_DIR"
mkdir -p "$BUILD_DIR"

echo "▸ Building $CONFIGURATION configuration…"
BUILD_ARGS=(
  -project Perch.xcodeproj
  -scheme Perch
  -configuration "$CONFIGURATION"
  -derivedDataPath "$DERIVED"
  build
)

if [[ "${SIGN_RELEASE:-0}" == "1" ]]; then
  : "${DEVELOPMENT_TEAM:?Set DEVELOPMENT_TEAM for signed release builds}"
  : "${CODE_SIGN_IDENTITY:?Set CODE_SIGN_IDENTITY for signed release builds}"
  BUILD_ARGS+=(
    CODE_SIGN_STYLE=Manual
    CODE_SIGNING_ALLOWED=YES
    CODE_SIGNING_REQUIRED=YES
    DEVELOPMENT_TEAM="$DEVELOPMENT_TEAM"
    CODE_SIGN_IDENTITY="$CODE_SIGN_IDENTITY"
  )
else
  BUILD_ARGS+=(
    CODE_SIGN_IDENTITY=
    CODE_SIGNING_REQUIRED=NO
    CODE_SIGNING_ALLOWED=NO
  )
fi

if command -v xcbeautify >/dev/null 2>&1; then
  xcodebuild "${BUILD_ARGS[@]}" | xcbeautify --quieter
else
  xcodebuild "${BUILD_ARGS[@]}"
fi

APP_PATH="$DERIVED/Build/Products/$CONFIGURATION/$APP_NAME.app"

if [[ ! -d "$APP_PATH" ]]; then
    echo "✗ Build failed: $APP_NAME.app not found at $APP_PATH"
    exit 1
fi

echo "▸ Staging DMG contents…"
mkdir -p "$STAGING"
cp -R "$APP_PATH" "$STAGING/"
ln -s /Applications "$STAGING/Applications"

echo "▸ Creating DMG at ${DMG_PATH}…"
rm -f "$DMG_PATH"
hdiutil create \
    -volname "$APP_NAME" \
    -srcfolder "$STAGING" \
    -ov \
    -format UDZO \
    "$DMG_PATH" > /dev/null

rm -rf "$STAGING"

SIZE=$(du -h "$DMG_PATH" | cut -f1)
echo "✓ Built $DMG_PATH ($SIZE)"
echo
echo "Next: drag the DMG to a Mac, mount it, drag Perch → Applications."
echo "For signed distribution, see scripts/notarize-notes.md."
