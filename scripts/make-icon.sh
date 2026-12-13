#!/bin/bash
# Regenerates AppIcon.icns (used by build.sh) and wheels/Assets.xcassets/AppIcon.appiconset (used by Xcode).
set -euo pipefail
cd "$(dirname "$0")/.."

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

swift scripts/make-icon.swift "$TMP/icon_1024.png"

ICONSET="$TMP/AppIcon.iconset"
APPICONSET=wheels/Assets.xcassets/AppIcon.appiconset
mkdir -p "$ICONSET" "$APPICONSET"
rm -f "$APPICONSET"/*.png

images=""
for pt in 16 32 128 256 512; do
    for scale in 1 2; do
        px=$((pt * scale))
        if [ "$scale" = 1 ]; then name="icon_${pt}x${pt}.png"; else name="icon_${pt}x${pt}@2x.png"; fi
        sips -z "$px" "$px" "$TMP/icon_1024.png" --out "$ICONSET/$name" >/dev/null
        cp "$ICONSET/$name" "$APPICONSET/$name"
        images+="    { \"idiom\" : \"mac\", \"size\" : \"${pt}x${pt}\", \"scale\" : \"${scale}x\", \"filename\" : \"$name\" },"$'\n'
    done
done

iconutil -c icns "$ICONSET" -o AppIcon.icns

cat > "$APPICONSET/Contents.json" <<EOF
{
  "images" : [
$(printf '%s' "$images" | sed '$ s/,$//')
  ],
  "info" : { "author" : "xcode", "version" : 1 }
}
EOF

echo "wrote AppIcon.icns and $APPICONSET"
