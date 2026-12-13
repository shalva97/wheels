#!/bin/bash
# Builds build/Wheels.app and build/Wheels.pkg without Xcode (set OUT=dir to build elsewhere).
#   ./build.sh                          ad-hoc signed
#   SIGN_IDENTITY="Developer ID Application: ..." ./build.sh
set -euo pipefail
cd "$(dirname "$0")"

NAME=Wheels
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
#
# Accessibility permission (TCC) remembers an app by its code signature's "designated requirement".
# For ad-hoc signatures that defaults to the binary's hash, so every build (local or CI) looks
# like a different app and the old Accessibility entry stops working. Pin the requirement to the
# bundle ID instead so all builds share one entry. A real Developer ID identity keeps its default.
BUNDLE_ID=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' Info.plist)
if [ -z "${SIGN_IDENTITY:-}" ]; then
    codesign --force --timestamp=none --sign - \
        --requirements "=designated => identifier \"$BUNDLE_ID\"" "$APP"
else
    codesign --force --timestamp=none --sign "$SIGN_IDENTITY" "$APP"
fi
codesign --verify --verbose "$APP"

# Component packages are relocatable by default: if Installer finds a copy of the app with the
# same bundle ID anywhere on disk (e.g. this build/ folder), it overwrites that copy instead of
# installing to /Applications. Turn that off so it always lands in /Applications.
COMPONENT_PLIST="$OUT/component.plist"
pkgbuild --analyze --root "$OUT" --filter '\.pkg$' --filter 'component\.plist$' "$COMPONENT_PLIST"
plutil -replace 0.BundleIsRelocatable -bool NO "$COMPONENT_PLIST"
pkgbuild --root "$OUT" --filter '\.pkg$' --filter 'component\.plist$' \
    --component-plist "$COMPONENT_PLIST" \
    --identifier "$BUNDLE_ID" \
    --version "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' Info.plist)" \
    --install-location /Applications \
    "$OUT/$NAME.pkg"
rm "$COMPONENT_PLIST"

echo "Built $APP and $OUT/$NAME.pkg"
