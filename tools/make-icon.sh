#!/bin/bash
# Renders the icons again from one master motif: the iPhone icon (Mobile/…/AppIcon.png, 1024 × 1024, full square).
# From it come the Mac icon (Resources/AppIcon.icns) and the picture in the README (docs/icon.png). To change the
# icon, replace the master and run this script.
set -euo pipefail
cd "$(dirname "$0")/.."
master=Mobile/MochiPhone/Assets.xcassets/AppIcon.appiconset/AppIcon.png
work="$(mktemp -d)"; trap 'rm -rf "$work"' EXIT
swiftc -parse-as-library -o "$work/make-icon" tools/make-icon/main.swift
"$work/make-icon" "$master" "$work/icon.png"
set="$work/AppIcon.iconset"; mkdir "$set"
for size in 16 32 128 256 512; do
    sips -z "$size" "$size" "$work/icon.png" --out "$set/icon_${size}x${size}.png" >/dev/null
    sips -z "$((size * 2))" "$((size * 2))" "$work/icon.png" --out "$set/icon_${size}x${size}@2x.png" >/dev/null
done
iconutil -c icns "$set" -o Resources/AppIcon.icns
cp "$work/icon.png" docs/icon.png
echo "Resources/AppIcon.icns and docs/icon.png updated from $master."
