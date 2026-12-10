#!/bin/bash
# Builds Mochi Squad and installs the app.
#   ./install.sh [target.app]     default: ~/Applications/Mochi Squad.app
# MOCHI_SIGN=<identity> signs with your own identity; without it the app is signed ad hoc.
# MOCHI_UNIVERSAL=1 builds one app for Apple silicon and Intel Macs (for the download; takes twice as long).
#
# The new app is put together and signed next to the target and then swapped in with one rename.
# An interrupted install therefore never leaves a half-updated app behind.
set -euo pipefail
cd "$(dirname "$0")"

app="${1:-$HOME/Applications/Mochi Squad.app}"
bundle_id="dev.mochisquad.app"
if [[ -e "$app" && "$(/usr/libexec/PlistBuddy -c 'Print CFBundleIdentifier' "$app/Contents/Info.plist" 2>/dev/null || true)" != "$bundle_id" ]]; then
    echo "Another application is already at the target: $app" >&2
    exit 1
fi

swift build -c release --product MochiSquad
bin="$(swift build -c release --show-bin-path)"
binary="$bin/MochiSquad"
if [[ "${MOCHI_UNIVERSAL:-}" == 1 ]]; then
    # Both architectures in one build through Xcode's build system: it builds the packages' build tools (SwiftTerm's
    # build-info plugin) for this Mac and only the app for both. A cross build with --triple would build those tools
    # for the other architecture too, and they cannot run here without Rosetta.
    developer="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"
    [[ -d "$developer" ]] || { echo "MOCHI_UNIVERSAL needs Xcode (set DEVELOPER_DIR)." >&2; exit 1; }
    DEVELOPER_DIR="$developer" swift build -c release --product MochiSquad --arch arm64 --arch x86_64 --scratch-path .build/universal
    binary="$(DEVELOPER_DIR="$developer" swift build -c release --arch arm64 --arch x86_64 --scratch-path .build/universal --show-bin-path)/MochiSquad"
    [[ "$(lipo -archs "$binary")" == *x86_64* && "$(lipo -archs "$binary")" == *arm64* ]] || { echo "The app is not universal." >&2; exit 1; }
fi

mkdir -p "$(dirname "$app")"
stage="$(mktemp -d "$(dirname "$app")/.mochi-install.XXXXXX")"
trap 'rm -rf "$stage"' EXIT
new="$stage/$(basename "$app")"
resources="$new/Contents/Resources"
mkdir -p "$new/Contents/MacOS" "$resources/whatsapp"
install -m 755 "$binary" "$new/Contents/MacOS/MochiSquad"
cp Resources/Info.plist "$new/Contents/Info.plist"
cp Resources/AppIcon.icns "$resources/"
cp marketplace/catalog.json "$resources/catalog.json"
cp -R Resources/BrandIcons "$resources/"
# Skill folders that marketplace skills bring along, and axe-core for the website preview checks.
cp -R Resources/Marketplace "$resources/"
cp Resources/axe.min.js "$resources/"
# Language folders: macOS shows its standard menus and permission dialogs in English or German.
cp -R Resources/en.lproj Resources/de.lproj "$resources/"
cp scripts/*.py scripts/wake.sh scripts/mochi-guide.md "$resources/"
cp scripts/whatsapp/bridge.mjs scripts/whatsapp/package.json scripts/whatsapp/package-lock.json "$resources/whatsapp/"
cp LICENSE NOTICE CHANGELOG.md CHANGELOG.de.md "$resources/"
install -m 644 .build/checkouts/SwiftTerm/LICENSE "$resources/SwiftTerm-LICENSE.txt"
install -m 644 Packages/DeskTap/LICENSE "$resources/Holo-LICENSE.txt"
# Sparkle's license from the artifact the framework comes from; it includes the notices of the code Sparkle bundles.
install -m 644 .build/artifacts/sparkle/Sparkle/LICENSE "$resources/Sparkle-LICENSE.txt"
if [[ -d "$bin/SwiftTerm_SwiftTerm.bundle" ]]; then
    ditto "$bin/SwiftTerm_SwiftTerm.bundle" "$resources/SwiftTerm_SwiftTerm.bundle"
fi

# Sparkle (updates). Its XPC services are only needed by sandboxed apps; Mochi Squad is not sandboxed.
sparkle=".build/artifacts/sparkle/Sparkle/Sparkle.xcframework/macos-arm64_x86_64/Sparkle.framework"
mkdir -p "$new/Contents/Frameworks"
ditto "$sparkle" "$new/Contents/Frameworks/Sparkle.framework"
rm -rf "$new/Contents/Frameworks/Sparkle.framework/Versions/B/XPCServices" "$new/Contents/Frameworks/Sparkle.framework/XPCServices"

# Hardened runtime as Apple requires it for notarization; local builds use it too, so they behave like the download.
# Signed from the inside out: Sparkle's helpers, Sparkle, then the app.
identity="${MOCHI_SIGN:--}"
# A copy built here without a Developer ID is marked as self-built: it never looks for or installs updates
# (see README). The download is signed with the Developer ID and keeps its updater.
if [[ "$identity" == - ]]; then
    /usr/libexec/PlistBuddy -c "Add :MochiSelfBuilt bool true" "$new/Contents/Info.plist"
fi
sign=(codesign --force --options runtime --sign "$identity")
[[ "$identity" != - ]] && sign+=(--timestamp)
framework="$new/Contents/Frameworks/Sparkle.framework"
"${sign[@]}" "$framework/Versions/B/Autoupdate" >/dev/null 2>&1
"${sign[@]}" "$framework/Versions/B/Updater.app" >/dev/null 2>&1
"${sign[@]}" "$framework" >/dev/null 2>&1
entitlements=Resources/MochiSquad.entitlements
if [[ "$identity" == - ]]; then
    # Ad hoc signatures carry no team, so the hardened runtime would refuse to load Sparkle into the app.
    # Only builds without a Developer ID relax this check; the download keeps it.
    entitlements="$stage/local.entitlements"
    cp Resources/MochiSquad.entitlements "$entitlements"
    /usr/libexec/PlistBuddy -c "Add :com.apple.security.cs.disable-library-validation bool true" "$entitlements"
elif [[ -f Resources/MochiSquad.provisionprofile ]]; then
    profile="$new/Contents/embedded.provisionprofile"
    cp Resources/MochiSquad.provisionprofile "$profile"
    security cms -D -i "$profile" > "$stage/profile.plist"
    entitlements="$stage/cloud.entitlements"
    cp Resources/MochiSquad.entitlements "$entitlements"
    buddy=/usr/libexec/PlistBuddy
    app_id="$("$buddy" -c 'Print :Entitlements:com.apple.application-identifier' "$stage/profile.plist")"
    team_id="$("$buddy" -c 'Print :Entitlements:com.apple.developer.team-identifier' "$stage/profile.plist")"
    [[ "$app_id" == *."$bundle_id" ]] || { echo "Wrong provisioning profile for $bundle_id" >&2; exit 1; }
    "$buddy" -c "Add :com.apple.application-identifier string $app_id" "$entitlements"
    "$buddy" -c "Add :com.apple.developer.team-identifier string $team_id" "$entitlements"
    "$buddy" -c "Add :com.apple.developer.icloud-container-environment string Production" "$entitlements"
    "$buddy" -c "Add :com.apple.developer.icloud-container-identifiers array" "$entitlements"
    "$buddy" -c "Add :com.apple.developer.icloud-container-identifiers:0 string iCloud.dev.mochisquad.link" "$entitlements"
    "$buddy" -c "Add :com.apple.developer.icloud-services array" "$entitlements"
    "$buddy" -c "Add :com.apple.developer.icloud-services:0 string CloudKit" "$entitlements"
fi
"${sign[@]}" --entitlements "$entitlements" "$new" >/dev/null 2>&1
codesign --verify --deep --strict "$new"
# What the signed app really carries decides what may be promised: with the iCloud profile, CloudKit must be in the
# final entitlements; without it the build is a local-network build, and says so.
if codesign -d --entitlements - --xml "$new" 2>/dev/null | grep -q "CloudKit"; then
    echo "iCloud: CloudKit entitlement present."
elif [[ -n "${profile:-}" ]]; then
    echo "The iCloud profile was embedded, but the signed app has no CloudKit entitlement." >&2
    exit 1
else
    echo "iCloud: none (this build reaches the iPhone in the local network only)."
fi

# Swap: the old app steps aside, the new one takes its place, then the old one goes.
if [[ -e "$app" ]]; then
    mv "$app" "$stage/previous.app"
    if ! mv "$new" "$app"; then
        mv "$stage/previous.app" "$app"
        echo "The new app could not be put in place; the previous one was kept." >&2
        exit 1
    fi
else
    mv "$new" "$app"
fi
echo "Installed: $app"
