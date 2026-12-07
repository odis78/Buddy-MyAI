#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
TMP=$(mktemp -d)
test_pid=$(sh -c 'echo "$PPID"')
mock_pid=
cleanup() {
  [ -z "$mock_pid" ] || kill "$mock_pid" 2>/dev/null || true
  rm -rf "$TMP"
}
trap cleanup EXIT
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
  token_file=$(mktemp "$TMP/codex-token.XXXXXX")
  printf '%s' test-token > "$token_file"
  BUDDY_CODEX_REMOTE_TEST=readiness \
  BUDDY_TEST_SERVER_PID="$test_pid" \
  BUDDY_READY_TIMEOUT_SECONDS=2 \
  BUDDY_READY_RETRY_SECONDS=0 \
  BUDDY_TEST_PATH="$TMP/bin" \
  sh "$ROOT/linux/codex-remote" "$token_file" 18768
  status=$?
  [ ! -e "$token_file" ] || { echo "FAIL token file not removed"; return 1; }
  return "$status"
}
out=$(FAKE_PROXY_READY=1 run_probe)
[ "$out" = BUDDY_READY ] || { echo "FAIL app-server readiness success: $out"; exit 1; }
echo "ok   app-server readiness success"

if out=$(FAKE_PROXY_READY=0 run_probe 2>&1); then
  echo "FAIL app-server timeout unexpectedly succeeded: $out"
  exit 1
fi
printf '%s\n' "$out" | grep -q '^BUDDY_START_ERROR readiness-timeout$' || {
  echo "FAIL app-server timeout returned: $out"; exit 1;
}
echo "ok   app-server readiness timeout"

(sleep 0.1) &
dead_pid=$!
wait "$dead_pid"
dead_token_file=$(mktemp "$TMP/codex-token.XXXXXX")
printf '%s' test-token > "$dead_token_file"
if out=$(BUDDY_CODEX_REMOTE_TEST=readiness BUDDY_TEST_SERVER_PID="$dead_pid" \
  BUDDY_READY_TIMEOUT_SECONDS=2 BUDDY_TEST_PATH="$TMP/bin" \
  sh "$ROOT/linux/codex-remote" "$dead_token_file" 18768 2>&1); then
  echo "FAIL exited app-server unexpectedly succeeded: $out"
  exit 1
fi
printf '%s\n' "$out" | grep -q '^BUDDY_START_ERROR app-server-exited$' || {
  echo "FAIL exited app-server returned: $out"; exit 1;
}
echo "ok   app-server exit detection"

# Verify existing App Server processes are detected without signalling them.
mock_proc="$TMP/mock-proc"
mkdir -p "$mock_proc/4242"
printf 'codex\000app-server\000--remote-control\000' > "$mock_proc/4242/cmdline"
token_file=$(mktemp "$TMP/codex-token.XXXXXX")
printf '%s' test-token > "$token_file"
out=$(BUDDY_CODEX_REMOTE_TEST=existing-server BUDDY_PROC_ROOT="$mock_proc" \
  sh "$ROOT/linux/codex-remote" "$token_file" 18768)
[ "$out" = "BUDDY_EXISTING_APP_SERVER 4242" ] || { echo "FAIL existing app-server detection: $out"; exit 1; }
[ ! -e "$token_file" ] || { echo "FAIL existing-server token file not removed"; exit 1; }
echo "ok   existing Codex App Server is detected without termination"

rm -rf "$mock_proc/4242"
token_file=$(mktemp "$TMP/codex-token.XXXXXX")
printf '%s' test-token > "$token_file"
out=$(BUDDY_CODEX_REMOTE_TEST=existing-server BUDDY_PROC_ROOT="$mock_proc" \
  sh "$ROOT/linux/codex-remote" "$token_file" 18768)
[ "$out" = "BUDDY_NO_EXISTING_APP_SERVER" ] || { echo "FAIL no-existing-server detection: $out"; exit 1; }
[ ! -e "$token_file" ] || { echo "FAIL no-existing-server token file not removed"; exit 1; }
echo "ok   new Codex session may proceed when no existing server is present"

# Exercise the real embedded Node probe against a local mock of Buddy's Streamable HTTP endpoint.
node - 18768 <<'MOCK' &
const http = require("node:http");
const server = http.createServer((req, res) => {
  let body = "";
  req.setEncoding("utf8");
  req.on("data", chunk => body += chunk);
  req.on("end", () => {
    if (req.headers.authorization !== "Bearer test-token") {
      res.writeHead(401).end();
      return;
    }
    let rpc;
    try { rpc = JSON.parse(body); } catch (_) { res.writeHead(400).end(); return; }
    if (rpc.method === "notifications/initialized" || rpc.method === "tools/list") {
      if (req.headers["mcp-protocol-version"] !== "2025-06-18") {
        res.writeHead(400).end();
        return;
      }
    }
    if (rpc.method === "notifications/initialized") {
      res.writeHead(202).end();
    } else if (rpc.method === "initialize") {
      res.writeHead(200, {"content-type":"application/json"}).end(JSON.stringify({
        jsonrpc:"2.0", id:rpc.id,
        result:{serverInfo:{name:"buddy-phone",version:"test"},protocolVersion:"2025-06-18"}
      }));
    } else if (rpc.method === "tools/list") {
      res.writeHead(200, {"content-type":"application/json"}).end(JSON.stringify({
        jsonrpc:"2.0", id:rpc.id, result:{tools:[{name:"read_screen"}]}
      }));
    } else {
      res.writeHead(404).end();
    }
  });
});
server.listen(Number(process.argv[2]), "127.0.0.1");
MOCK
mock_pid=$!
sleep 0.2
mcp_probe() {
  token_file=$(mktemp "$TMP/codex-token.XXXXXX")
  printf '%s' "$1" > "$token_file"
  BUDDY_CODEX_REMOTE_TEST=mcp-readiness \
  BUDDY_MCP_READY_TIMEOUT_SECONDS=2 \
  BUDDY_MCP_READY_RETRY_SECONDS=0 \
  sh "$ROOT/linux/codex-remote" "$token_file" 18768
  status=$?
  [ ! -e "$token_file" ] || { echo "FAIL MCP token file not removed"; return 1; }
  return "$status"
}
out=$(mcp_probe test-token)
[ "$out" = BUDDY_MCP_READY ] || { kill "$mock_pid" 2>/dev/null || true; echo "FAIL MCP handshake: $out"; exit 1; }
echo "ok   authenticated MCP initialize and tools/list"

if out=$(mcp_probe wrong-token 2>&1); then
  kill "$mock_pid" 2>/dev/null || true
  echo "FAIL unauthorized MCP unexpectedly succeeded: $out"
  exit 1
fi
printf '%s\n' "$out" | grep -q '^BUDDY_START_ERROR phone-mcp-readiness-timeout$' || {
  kill "$mock_pid" 2>/dev/null || true
  echo "FAIL MCP auth failure returned: $out"; exit 1;
}
kill "$mock_pid" 2>/dev/null || true
mock_pid=
echo "ok   MCP authorization failure blocks startup"

bad_token_file=$(mktemp "$TMP/codex-token.XXXXXX")
printf '%s' test-token > "$bad_token_file"
if BUDDY_CODEX_REMOTE_TEST=readiness sh "$ROOT/linux/codex-remote" "$bad_token_file" not-a-port >/dev/null 2>&1; then
  echo "FAIL invalid port accepted"
  exit 1
fi
echo "ok   MCP port validation"

grep -Fq '127.0.0.1:${MCP_PORT}/mcp' "$ROOT/linux/codex-remote"
! grep -Fq '127.0.0.1:8766/mcp' "$ROOT/linux/codex-remote"
grep -Fq 'method: "initialize"' "$ROOT/linux/codex-remote"
grep -Fq 'method: "tools/list"' "$ROOT/linux/codex-remote"
grep -Fq 'mcp-protocol-version' "$ROOT/linux/codex-remote"
grep -Fq 'names.includes("read_screen")' "$ROOT/linux/codex-remote"
! grep -Fq 'export BUDDY_TOKEN=${1:-}' "$ROOT/linux/codex-remote"
grep -Fq 'BUDDY_TOKEN=$(cat "$TOKEN_FILE" 2>/dev/null)' "$ROOT/linux/codex-remote"
! grep -Fq 'Prefs.token(app), Integer.toString(McpServer.PORT)' "$ROOT/app/src/main/java/app/buddy/assistant/CodexRemote.java"
grep -Fq 'Os.chmod(tokenFile.getAbsolutePath(), 0600)' "$ROOT/app/src/main/java/app/buddy/assistant/CodexRemote.java"
grep -Fq '"/root/.cache/buddy/" + tokenFile.getName()' "$ROOT/app/src/main/java/app/buddy/assistant/CodexRemote.java"
grep -Fq "mcp_servers.phone.required=true" "$ROOT/linux/codex-remote"
grep -Fq "mcp_servers.phone.startup_timeout_sec=90" "$ROOT/linux/codex-remote"
grep -Fq "mcp_optional_startup_grace_ms=0" "$ROOT/linux/codex-remote"
! grep -Fq "pkill -f" "$ROOT/linux/codex-remote"
grep -Fq "BUDDY_START_ERROR existing-app-server" "$ROOT/linux/codex-remote"
echo "ok   MCP probe requires protocol initialization and phone tools"
echo "ok   Codex token is read from a one-time private file, not argv"
echo "ok   Codex thread startup requires Phone MCP readiness"
echo "ok   existing Codex process is never force-killed"
echo "12 checks, 0 failed"
