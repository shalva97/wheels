#!/bin/bash
# Builds build/ScrollKT.app and build/ScrollKT.pkg without Xcode.
#   ./build.sh                          ad-hoc signed
#   SIGN_IDENTITY="Developer ID Application: ..." ./build.sh
set -euo pipefail
cd "$(dirname "$0")"

NAME=ScrollKT
OUT=build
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

pkgbuild --component "$APP" --install-location /Applications "$OUT/$NAME.pkg"

echo "Built $APP and $OUT/$NAME.pkg"
