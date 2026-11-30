#!/bin/sh
# Read-only compatibility preflight for the official OpenAI tunnel-client.
# Does not install files, start a daemon, modify DNS, or read/print credentials.
set -eu

BIN="${JITI_TUNNEL_CLIENT_BIN:-}"
if [ -z "$BIN" ]; then
  BIN="$(command -v tunnel-client 2>/dev/null || command -v tunnel-client-runtime 2>/dev/null || true)"
fi

section() { printf '\n== %s ==\n' "$1"; }
result() { printf '%-28s %s\n' "$1" "$2"; }

section "Kernel and architecture"
result "uname" "$(uname -s 2>/dev/null || printf unavailable)"
result "machine" "$(uname -m 2>/dev/null || printf unavailable)"
result "userspace" "$(if [ -r /etc/alpine-release ]; then printf Alpine; elif [ -r /etc/os-release ]; then sed -n 's/^ID=//p' /etc/os-release | head -n 1 | tr -d '\"'; else printf unknown; fi)"

section "Required tools"
for tool in curl sha256sum unzip python3 getent file readelf; do
  if command -v "$tool" >/dev/null 2>&1; then
    result "$tool" present
  else
    result "$tool" missing
  fi
done

section "Resolver configuration"
if [ -r /etc/resolv.conf ]; then
  if grep -Eq '^[[:space:]]*nameserver[[:space:]]+' /etc/resolv.conf; then
    result "/etc/resolv.conf" readable-with-nameserver
  else
    result "/etc/resolv.conf" readable-but-no-nameserver
  fi
else
  result "/etc/resolv.conf" missing-or-unreadable
fi

if command -v getent >/dev/null 2>&1; then
  if getent ahosts api.openai.com >/dev/null 2>&1; then
    result "DNS api.openai.com" resolved
  else
    result "DNS api.openai.com" FAILED
  fi
else
  result "DNS api.openai.com" not-tested-getent-missing
fi

section "Outbound HTTPS"
if command -v curl >/dev/null 2>&1; then
  code="$(curl --silent --show-error --output /dev/null --write-out '%{http_code}' --connect-timeout 8 --max-time 15 https://api.openai.com/v1/tunnels 2>/dev/null || true)"
  case "$code" in
    401|403|404|405) result "api.openai.com HTTPS" "reachable (HTTP $code; no credentials sent)" ;;
    2??) result "api.openai.com HTTPS" "reachable (HTTP $code; no credentials sent)" ;;
    "") result "api.openai.com HTTPS" FAILED ;;
    *) result "api.openai.com HTTPS" "HTTP $code (investigate)" ;;
  esac
else
  result "api.openai.com HTTPS" not-tested-curl-missing
fi

section "Tunnel-client binary"
if [ -n "$BIN" ] && [ -x "$BIN" ]; then
  result "binary" "$BIN"
  "$BIN" --version 2>&1 | head -n 3 || true
  if command -v file >/dev/null 2>&1; then
    file "$BIN"
  fi
  if command -v readelf >/dev/null 2>&1; then
    readelf -l "$BIN" 2>/dev/null | grep -E 'interpreter|Requesting program interpreter' || true
  fi
  printf '\nQuickstart help (first 24 lines):\n'
  "$BIN" help quickstart 2>&1 | head -n 24 || true
else
  result "binary" "not installed; set JITI_TUNNEL_CLIENT_BIN to test a candidate"
fi

printf '\nPRE-FLIGHT ONLY: no tunnel was created or started, and no credentials were read.\n'
