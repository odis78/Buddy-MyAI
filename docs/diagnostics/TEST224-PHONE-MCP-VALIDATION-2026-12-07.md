# Test224 Phone MCP Recovery and Validation Checkpoint

**Date:** 2026-12-07  
**Device:** Infinix NOTE 30 Pro X678B, Android 14  
**Installed package:** `app.buddy.myai.gt.test224`  
**Installed version:** `2.3.24-GT.2-test224` (versionCode 224)  
**Purpose:** Preserve today's non-destructive investigation, confirmed fixes/behavior, and remaining unknowns.

## Executive result

The internal Buddy Phone MCP endpoint was successfully authenticated and exercised from Buddy's Alpine/PRoot Linux environment using the bearer token read from the running Codex process environment. The MCP server initialized successfully, returned its tool catalogue, and executed a real `read_screen` call that returned the current Android UI hierarchy.

This proves that the local Phone MCP endpoint is alive, accepts the Codex process token, exposes tools, and can read the Android UI.

**It does not prove that the Codex agent's own app-server session registered the Phone MCP server or invoked its tools itself.** The successful MCP requests in this audit were issued by a separate `curl` client using the token obtained from Codex's environment.

## REA 6.5.0 installed runtime validation

Today's installed REA check reported a healthy base MCP runtime:

- REA package: `rea-agents@6.5.0`.
- Doctor: **207/207 tools healthy**.
- Prompt catalogue: **6/6 prompts available**.
- Catalogue SHA-256: `907376832cac5bf268cd9d5ca63c98ec8f42509977d0b1461f9d911ba7bffc15`.
- `binary_session`: passed.
- The base MCP runtime works without the five optional external submodules (Binwalk, Unblob, JADX headless MCP, Ghidra NativeAOT, and Wakaru). Keep those optional and do not make them a prerequisite for the base build.
- The installed REA runtime is a protected working component. Do not restart, replace, or modify it as part of this candidate build.

The separate `/root/rea-source` checkout is not a healthy source worktree: its optional submodule directories are empty/no-`.git`, and its Git worktree reports `fatal: bad object HEAD`. This source-checkout problem does not invalidate the already installed and validated REA 6.5.0 runtime. Preserve it for separate source recovery; do not repair it in place.

The candidate CI independently rebuilds and smoke-tests the pinned REA 6.5.0 package on Alpine ARM64 before embedding it in the candidate APK. This CI smoke test does not restart or replace the installed phone runtime.

## Confirmed runtime state

At the latest Android process audit:

- Buddy app process: PID `18265`.
- Tunnel Client: PID `18337`.
- REA PRoot/Node branch: PRoot PID `18354`, Node PID `18357`, command `/usr/bin/node /root/rea/scripts/rea.mjs mcp`.
- Codex PRoot branch: PRoot PID `18381`, shell PID `18387`, Codex PID `18394`.
- SSH server branch: PRoot PID `18400`, sshd PID `18402`.
- BuddyService and BuddyRuntimeService were active; RuntimeService was foreground. Both showed `restartCount=1`, `crashCount=0`.
- Android `ss -lntp` showed a listener on `127.0.0.1:18768`; it also showed `127.0.0.1:8767` listening. Process ownership for 8767 was not established in this audit.
- Termux-to-Buddy-Linux SSH worked: `ssh buddy 'echo BUDDY_LINUX_CONNECTED'` returned `BUDDY_LINUX_CONNECTED`.

### Important process restart history

Earlier Android exit information recorded Buddy PID `9228` terminated with SIGKILL (status 9) at approximately 12:59:15 local time. Android logged the death of its child process tree and scheduled BuddyRuntimeService/BuddyService restarts. A new Buddy process and runtime tree subsequently appeared.

The sender and reason for SIGKILL were **not established**. Memory pressure was observed, but there was no evidence proving LMK killed Buddy. Do not attribute the SIGKILL to LMK or to a specific user action without further evidence.

## MCP protocol validation performed

Endpoint: `http://127.0.0.1:18768/mcp`  
Protocol version: `2025-06-18`  
Server: `buddy-phone`  
Server version: `2.3.24-GT.2`

Using the bearer token read from `/proc/<Codex PID>/environ` without printing the token:

1. `initialize` returned HTTP 200, protocol version `2025-06-18`, serverInfo `buddy-phone`.
2. `tools/list` returned HTTP 200 and a tool catalogue including `read_screen`, `tap`, `open_app`, `phone_shell`, and other phone tools.
3. `tools/call` for `read_screen` returned HTTP 200 and the Android UI hierarchy (screen 1080x2172; active app Termux).
4. A prior unauthenticated GET `/health` returned HTTP 401 `unauthorized`, confirming the endpoint requires authentication. This was not treated as a server failure.

The `read_screen` operation was read-only. No tap, typing, settings change, service restart, config edit, or APK installation was performed during these checks.

## Codex agent-session registration remains unverified

A read-only audit searched `/root/.codex/logs` and `/root/.codex` for `*.log` and `*.jsonl` files and searched for phone MCP startup/tool events.

Result:
- The only matching log file found was `/root/.codex/log/codex-login.log`.
- No Codex app-server log or `phone` / `read_screen` startup event was found by that search.

Therefore:
- Local authenticated Phone MCP availability: **confirmed**.
- Tool catalogue availability from the MCP server: **confirmed**.
- Successful read-only Android UI call through MCP: **confirmed**.
- Codex app-server's own MCP registration and agent-side tool invocation: **not yet confirmed**.

Do not claim that Codex itself has successfully used the Phone MCP tools until an agent-session-level trace or equivalent end-to-end test proves it.

## Diagnostic caveats and lessons

- Inside Buddy PRoot, `ps -ef` returned `ps: Unable to get system boot time`. This is a PRoot/proc environment limitation for that command, not proof that Codex or REA are stopped. Use Android `adb shell ps` or carefully scoped `/proc` inspection for process evidence.
- Android `adb shell ss -lntp` could enumerate listeners but reported `Cannot open netlink socket: Permission denied`; this did not prevent listing the available sockets.
- Android shell access to Buddy's app-private runtime directory was denied, as expected under Android app sandboxing. Do not bypass the sandbox.
- A Termux manager status of `bridge: STOPPED` / `droidmcp: STOPPED` describes those separate Termux tunnel processes; it does not describe the internal Buddy Phone MCP service on port 18768.
- Earlier Termux Bridge and DroidMCP processes had each started and their local `/readyz` checks returned HTTP 200, but later disappeared. Control-plane DNS failures were logged. The precise reason for their exit remains unknown. Keep this separate from the currently validated internal Phone MCP path.
- Do not expose bearer tokens, secret values, or process environment contents in logs or documentation.

## Protected baseline and change policy

- Keep the installed Test224 baseline intact.
- No config files, credentials, tunnel profiles, services, or installed APK were changed as part of this validation.
- No service was restarted and no PR APK was installed.
- Continue with read-only audits first; distinguish facts, hypotheses, and unknowns.
- Preserve rollback and backups. Do not delete staging/backup data.
- Do not change Bridge configuration or `runtime.env` without explicit approval.
- Do not stop, restart, replace, rebuild, or uninstall working components without proven necessity and explicit approval.
- The next work should be isolated on a separate source branch and tested before integration.

## Next validation step

Determine whether the Codex app-server process actually registers the `phone` MCP server and makes its tools available to an agent session. Prefer existing diagnostics or a non-destructive test harness. Do not infer agent-side registration solely from the local endpoint handshake.

## Evidence classification

| Claim | Status |
|---|---|
| SSH from Termux into Buddy Linux | Confirmed |
| Codex and REA processes present in Android process table | Confirmed at audit time |
| Phone MCP listener on 127.0.0.1:18768 | Confirmed at audit time |
| Token present in Codex process environment | Confirmed without revealing value |
| Authenticated MCP initialize | Confirmed, HTTP 200 |
| MCP tools/list | Confirmed, HTTP 200 |
| Authenticated read_screen | Confirmed, HTTP 200 |
| Codex agent-session registration of Phone MCP | Unknown |
| Codex agent itself invoking read_screen | Not demonstrated |
| Cause of earlier Buddy SIGKILL | Unknown |
| Cause of Termux Bridge/DroidMCP process disappearance | Unknown |
| Test224 binary provenance matching a source commit byte-for-byte | Not established by this audit |
