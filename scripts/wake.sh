#!/bin/sh
# Mochi Squad: wakes the Mac shortly before its routines.
# Runs as root through launchd (installed once with the user's admin password), because only root may schedule wakes.
# It reads nothing but times from the user's list: lines of ten digits (Unix seconds); anything else is ignored.
#   wake.sh <times file> <state file>
# The state file (root-owned) remembers which wakes this script scheduled, so it cancels only its own.
PMSET="${MOCHI_PMSET:-/usr/bin/pmset}"
times="$1"
state="$2"
[ -n "$times" ] && [ -n "$state" ] || exit 64
now=$(date +%s)
limit=$((now + 8 * 86400))

stamp() { date -r "$1" '+%m/%d/%y %H:%M:%S'; }

wanted=""
if [ -f "$times" ] && [ ! -L "$times" ]; then
    wanted=$(head -c 4096 "$times" | grep -E '^[0-9]{10}$' | sort -un | while read -r t; do
        if [ "$t" -gt "$now" ] && [ "$t" -le "$limit" ]; then echo "$t"; fi
    done | head -n 64)
fi

: > "$state.new"
# Wakes scheduled earlier that are no longer wanted. One that could not be cancelled stays in the state,
# so the next run tries again.
if [ -f "$state" ]; then
    for t in $(grep -E '^[0-9]{10}$' "$state"); do
        printf '%s\n' "$wanted" | grep -qx "$t" && continue
        [ "$t" -gt "$now" ] || continue
        "$PMSET" schedule cancel wake "$(stamp "$t")" MochiSquad >/dev/null 2>&1 || echo "$t" >> "$state.new"
    done
fi
for t in $wanted; do
    if ! grep -qx "$t" "$state" 2>/dev/null; then
        "$PMSET" schedule wake "$(stamp "$t")" MochiSquad >/dev/null 2>&1 || continue
    fi
    echo "$t" >> "$state.new"
done
mv "$state.new" "$state"
