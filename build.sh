#!/bin/bash
# Builds build/ScrollKT.app and build/ScrollKT.pkg without Xcode (set OUT=dir to build elsewhere).
#   ./build.sh                          ad-hoc signed
#   SIGN_IDENTITY="Developer ID Application: ..." ./build.sh
set -euo pipefail
cd "$(dirname "$0")"

NAME=ScrollKT
OUT="${OUT:-build}"
APP="$OUT/$NAME.app"

rm -rf "$OUT"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

swiftc -O \
    -swift-version 5 \
    -default-isolation MainActor \
    -target arm64-apple-macos13.0 \
    -o "$APP/Contents/MacOS/$NAME" \
    wheels/*.swift

cp Info.plist "$APP/Contents/Info.plist"
if [ -f AppIcon.icns ]; then
    cp AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
else
    echo "warning: AppIcon.icns not found, building without an icon" >&2
fi

# Not sandboxed on purpose: event taps that modify events don't work in App Sandbox.
codesign --force --timestamp=none --sign "${SIGN_IDENTITY:--}" "$APP"
codesign --verify --verbose "$APP"

# Component packages are relocatable by default: if Installer finds a copy of the app with the
# same bundle ID anywhere on disk (e.g. this build/ folder), it overwrites that copy instead of
# installing to /Applications. Turn that off so it always lands in /Applications.
COMPONENT_PLIST="$OUT/component.plist"
pkgbuild --analyze --root "$OUT" --filter '\.pkg$' --filter 'component\.plist$' "$COMPONENT_PLIST"
plutil -replace 0.BundleIsRelocatable -bool NO "$COMPONENT_PLIST"
pkgbuild --root "$OUT" --filter '\.pkg$' --filter 'component\.plist$' \
    --component-plist "$COMPONENT_PLIST" \
    --identifier io.github.shalva97.scrollkt \
    --version "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' Info.plist)" \
    --install-location /Applications \
    "$OUT/$NAME.pkg"
rm "$COMPONENT_PLIST"

echo "Built $APP and $OUT/$NAME.pkg"
