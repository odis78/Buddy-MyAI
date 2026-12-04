#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
TMP=$(mktemp -d)
test_pid=$(sh -c 'echo "$PPID"')
trap 'rm -rf "$TMP"' EXIT
mkdir -p "$TMP/bin"
cat >"$TMP/bin/codex" <<'FAKE'
#!/bin/sh
if [ "$1" = app-server ] && [ "$2" = proxy ]; then
  [ "${FAKE_PROXY_READY:-0}" = 1 ]
  exit $?
fi
exit 0
FAKE
chmod +x "$TMP/bin/codex"
run_probe() {
  BUDDY_CODEX_REMOTE_TEST=readiness \
  BUDDY_TEST_SERVER_PID="$test_pid" \
  BUDDY_READY_TIMEOUT_SECONDS=2 \
  BUDDY_READY_RETRY_SECONDS=0 \
  BUDDY_TEST_PATH="$TMP/bin" \
  sh "$ROOT/linux/codex-remote" test-token 18768
}
out=$(FAKE_PROXY_READY=1 run_probe)
[ "$out" = BUDDY_READY ] || { echo "FAIL success probe: $out"; exit 1; }
echo "ok   readiness success"

if out=$(FAKE_PROXY_READY=0 run_probe 2>&1); then
  echo "FAIL timeout probe unexpectedly succeeded: $out"
  exit 1
fi
printf '%s\n' "$out" | grep -q '^BUDDY_START_ERROR readiness-timeout$' || {
  echo "FAIL timeout probe returned: $out"; exit 1;
}
echo "ok   readiness timeout"

(sleep 0.1) &
dead_pid=$!
wait "$dead_pid"
if out=$(BUDDY_CODEX_REMOTE_TEST=readiness BUDDY_TEST_SERVER_PID="$dead_pid" \
  BUDDY_READY_TIMEOUT_SECONDS=2 BUDDY_TEST_PATH="$TMP/bin" \
  sh "$ROOT/linux/codex-remote" test-token 18768 2>&1); then
  echo "FAIL exited server unexpectedly succeeded: $out"
  exit 1
fi
printf '%s\n' "$out" | grep -q '^BUDDY_START_ERROR app-server-exited$' || {
  echo "FAIL exited-server probe returned: $out"; exit 1;
}
echo "ok   app-server exit"

if BUDDY_CODEX_REMOTE_TEST=readiness sh "$ROOT/linux/codex-remote" token not-a-port >/dev/null 2>&1; then
  echo "FAIL invalid port accepted"
  exit 1
fi
echo "ok   MCP port validation"

grep -Fq '127.0.0.1:${MCP_PORT}/mcp' "$ROOT/linux/codex-remote"
! grep -Fq '127.0.0.1:8766/mcp' "$ROOT/linux/codex-remote"
echo "ok   runtime MCP port wiring"
echo "5 checks, 0 failed"
