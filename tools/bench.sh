#!/bin/bash
# Performance benchmarks of the Mac app, in an isolated temporary home with stand-in clients. Nothing here touches
# the real home, the installed app or a real Claude Code or Codex.
#
#   ./tools/bench.sh              all measurements, results as JSON lines on stdout and in .build/bench/results.jsonl
#   ./tools/bench.sh python       only the history.py parse times (large Claude and Codex journals)
#
# The Swift part runs the opt-in suite PerformanceBenchmarks of the test target (MOCHI_BENCH=1) in a fresh process
# per measurement, so the cold start is really cold.
set -euo pipefail
cd "$(dirname "$0")/.."
root=$(pwd)
out="$root/.build/bench"
mkdir -p "$out"
results="$out/results.jsonl"
: > "$results"

home=$(mktemp -d "${TMPDIR:-/tmp}/mochi-bench-home.XXXXXX")
home=$(cd "$home" && pwd -P)
trap 'rm -rf "$home"' EXIT
mkdir -p "$home/.local/bin" "$home/Squad" "$home/.claude/projects"
# Stand-in clients: answer --version and the sign-in check at once, nothing else.
cat > "$home/.local/bin/claude" <<'SH'
#!/bin/sh
case "$1" in
  --version) echo "2.1.400 (Claude Code)";;
  auth) echo '{"loggedIn": true, "authMethod": "claude.ai"}';;
  *) exit 0;;
esac
SH
cat > "$home/.local/bin/codex" <<'SH'
#!/bin/sh
case "$1" in
  --version) echo "codex-cli 0.200.0";;
  login) echo "Logged in using ChatGPT";;
  *) exit 0;;
esac
SH
chmod +x "$home/.local/bin/claude" "$home/.local/bin/codex"

python_bench() {
    HOME="$home" /usr/bin/python3 -B tools/bench_history.py "$home/journals" | tee -a "$results"
}

swift_bench() {
    DEVELOPER_DIR=${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer} swift build --build-tests >/dev/null || return 1
    local failed=0
    for test in ${MOCHI_BENCH_ONLY:-coldStart sendToBubble longChat idleCPU}; do
        HOME="$home" CFFIXED_USER_HOME="$home" MOCHI_BENCH=1 MOCHI_BENCH_OUT="$results" MOCHI_SCRIPTS="$root/scripts" \
            PATH="$home/.local/bin:/usr/bin:/bin" \
            DEVELOPER_DIR=${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer} \
            swift test --skip-build --filter "PerformanceBenchmarks/$test" >"$out/$test.log" 2>&1 || { echo "$test failed, see $out/$test.log" >&2; failed=1; }
        # A run without its result line is a failure too, not a quiet success.
        grep "\"bench\": *\"$test" "$results" || { echo "$test wrote no result" >&2; failed=1; }
    done
    return $failed
}

case "${1:-all}" in
    python) python_bench ;;
    swift) swift_bench ;;
    *) status=0; swift_bench || status=1; python_bench || status=1; exit $status ;;
esac
