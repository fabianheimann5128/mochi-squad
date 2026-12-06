#!/bin/bash
# Runs the four test suites of Mochi Squad:
#
#   mac     the Mac app (Swift Testing, `swift test` in the repository root)
#   python  the Python helpers (`unittest` in Tests/python)
#   link    the MochiLink package shared by Mac and iPhone (`swift test` in Packages/MochiLink)
#   iphone  the iPhone app's UI tests (`xcodebuild test` on an iOS Simulator; needs Xcode)
#
#   ./tools/test.sh                 all four
#   ./tools/test.sh mac python      only the ones named
#
# Without Xcode (command line tools only) the Swift test framework lives with the command line tools; the paths it
# needs are then added. The iPhone suite needs Xcode with an iOS Simulator: without one it is skipped with a warning,
# and with MOCHI_REQUIRE_ALL=1 (as in CI) a skipped suite counts as a failure.
# MOCHI_SIMULATOR picks the simulator by name or id; otherwise a plain iPhone (such as "iPhone 18 Pro") is used.
set -euo pipefail
cd "$(dirname "$0")/.."
root=$(pwd)

suites=("$@")
[[ ${#suites[@]} -eq 0 ]] && suites=(mac python link iphone)
for suite in "${suites[@]}"; do
    case "$suite" in mac|python|link|iphone) ;; *) echo "Unknown suite: $suite (mac, python, link, iphone)" >&2; exit 2 ;; esac
done

flags=()
clt=/Library/Developer/CommandLineTools
if [[ "$(xcode-select -p)" == "$clt" ]]; then
    f="$clt/Library/Developer/Frameworks"
    flags=(-Xswiftc -F -Xswiftc "$f" -Xlinker -F -Xlinker "$f" -Xlinker -rpath -Xlinker "$f"
           -Xlinker -rpath -Xlinker "$clt/Library/Developer/usr/lib"
           -Xswiftc -plugin-path -Xswiftc "$clt/usr/lib/swift/host/plugins/testing")
fi

skipped=()

# The id of the simulator for the UI tests: the one MOCHI_SIMULATOR names, or a plain iPhone.
simulator() {
    xcrun simctl list devices available -j | /usr/bin/python3 -c '
import json, os, sys
wanted = os.environ.get("MOCHI_SIMULATOR", "")
import re
phones = [d for runtime, devices in json.load(sys.stdin)["devices"].items() if "iOS" in runtime for d in devices]
if wanted:
    picked = [d for d in phones if wanted in (d["name"], d["udid"])]
else:
    # A plain iPhone first: the UI tests expect the tab bar of a phone-sized screen (not a foldable or an iPad).
    picked = [d for d in phones if re.fullmatch(r"iPhone \d+( Pro( Max)?| Plus)?", d["name"])]
    picked = picked or [d for d in phones if d["name"].startswith("iPhone")]
if not picked:
    sys.exit(1)
print(picked[0]["udid"])'
}

for suite in "${suites[@]}"; do
    echo "== $suite"
    case "$suite" in
    mac)
        swift test ${flags[@]+"${flags[@]}"} ;;
    python)
        /usr/bin/python3 -B -W error::ResourceWarning -m unittest discover -s Tests/python ;;
    link)
        (cd Packages/MochiLink && swift test ${flags[@]+"${flags[@]}"}) ;;
    iphone)
        if [[ "$(xcode-select -p)" == "$clt" ]] || ! xcrun --find simctl >/dev/null 2>&1; then
            echo "Skipped: the iPhone tests need Xcode (xcode-select -s /Applications/Xcode.app)." >&2
            skipped+=(iphone); continue
        fi
        if ! device=$(simulator); then
            echo "Skipped: no iOS Simulator available (add one in Xcode, Settings, Components)." >&2
            skipped+=(iphone); continue
        fi
        # Simulator builds need no Apple team (see Mobile/Signing.xcconfig).
        # On CI the UI tests learn it (xcodebuild hands TEST_RUNNER_ variables to the tests without the prefix).
        if [[ -n "${CI:-}" ]]; then export TEST_RUNNER_MOCHI_CI=1; fi
        xcodebuild test -project Mobile/MochiPhone.xcodeproj -scheme MochiPhone \
            -destination "id=$device" -derivedDataPath "$root/.build/iphone" -quiet ;;
    esac
done

if [[ ${#skipped[@]} -gt 0 ]]; then
    echo "Not run: ${skipped[*]}." >&2
    [[ "${MOCHI_REQUIRE_ALL:-0}" == 1 ]] && exit 1
fi
echo "All requested suites passed."
