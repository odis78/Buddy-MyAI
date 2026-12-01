# GT: migration from the original Buddy application

Status: architecture decision and implementation plan  
Target branch: `feature/gt-buddy-chatgpt-integration`  
Baseline: `f774238260354787e9666a0279fed8f7c0fe935c`

## Product decision

GT is a branded and adapted continuation of the full Buddy Android application, not a separate minimal Android shell. The original Android application, Linux/PRoot environment, chat UI, accessibility service, phone tools, MCP server, onboarding, settings, voice, notifications, approvals, sessions, and agent runtime are the functional baseline.

The previous minimal Jiti Android scaffold is not the product implementation and must not be used as the foundation for the user-facing GT application.

## Non-negotiable preservation rules

1. Start from the exact Buddy-MyAI baseline commit above in this isolated branch.
2. Keep changes additive and narrowly scoped. Do not delete or replace working Buddy subsystems merely to simplify integration.
3. Do not modify protected Buddy/Test220, Test224, Test225, or other established branches/builds.
4. Do not stop, reuse, rotate, overwrite, or reconfigure existing Termux tunnel processes, profiles, credentials, or PID files.
5. Keep GT tunnel state, ports, profile paths, secrets, process supervision, and logs isolated from all existing tunnel installations.
6. Never report a tunnel as connected based only on a process PID, open port, or HTTP liveness response. Require protocol initialize, tools/list, and a harmless real tool call.
7. No destructive repair/reset. Diagnostics are read-only. Repair is transactional, scoped to GT-owned resources, backs up current GT state, explains planned changes, and rolls back on failure.

## Product scope

Retain the original Buddy capabilities unless an audit proves a specific feature incompatible and a replacement is documented:
- Chats, chat history, sessions, bubble, chat streaming, attachments, search.
- Accessibility service, screen reading, taps, typing, scrolling, app launching, and guarded approvals.
- Linux/Alpine under PRoot, bundled runtime assets, shell and developer tools.
- MCP server and phone tools.
- Voice input/output, notification rules, background work, sub-agents, SSH/remote features where supported.
- Onboarding, permissions guidance, settings, themes, localization, and update flow.

Branding should become GT in user-visible names, icons, labels, and documentation. The package identity decision for this isolated product branch is already made: release `app.buddy.myai.gt`; CI debug/test build `app.buddy.myai.gt.test`. This intentionally installs as a separate app and does not update the original Buddy package or protected Test220/Test224/Test225 builds. The release signing key and continuity are still unverified; do not claim update compatibility or publish an installable release until the same release key is confirmed. CI's automatically generated debug signature is not proof of stable signing continuity between workflow runs.

## ChatGPT integration: separate the two paths

A. In-app ChatGPT-plan experience: audit and retain the original Codex integration and its official sign-in/session flow. This is the route for using a user's ChatGPT plan inside GT. Do not ask the user to paste access tokens into chat or hardcode credentials.

B. ChatGPT-to-phone MCP connectivity: adapt the original local phone MCP server for an isolated GT OpenAI Secure MCP Tunnel profile. This is a separate transport path and must not be conflated with Codex sign-in. Validate the official tunnel client's actual requirements, platform tunnel identity, runtime credential scopes, supported headers, Android/PRoot compatibility, and ChatGPT connector onboarding before claiming this path works.

The two paths may share the same guarded phone-tool implementation, but must not share credentials or accidentally expose local phone-control ports.

## Tunnel and port architecture

- Preserve the original local MCP listener's loopback-only security boundary.
- Historical port allocation is confirmed and must be preserved unless a measured conflict requires a new migration: original Buddy local MCP uses `127.0.0.1:8765`; Buddy-MyAI/GT local MCP uses `127.0.0.1:8766`. `linux/buddy-run` and `linux/codex-remote` must use the GT `8766` endpoint. The external `mcp-bridge` package retains `8765` as its default for original Buddy; its documentation now explicitly tells GT users to set `BUDDY_URL` to port `8766`. The previous `EADDRINUSE` incident was caused by both applications using `8765`; moving the fork to `8766` was the tested design correction. Do not move GT to `18768`/`18769` based on guesswork: those ports have not been established as free local MCP ports. Keep this reservation explicit and check socket ownership before future port changes.
- Give GT its own config directory, credential files, PID/state directory, health endpoints, logs, and supervisor.
- Bind admin/health interfaces to loopback only.
- Never expose arbitrary shell, ADB, SSH, or unrestricted command execution through a public tunnel.
- Keep existing approval gates for sensitive actions.
- Define explicit states: STOPPED, STARTING, LOCAL_READY, TUNNEL_CONNECTING, CONNECTED, DEGRADED, FAILED.
- CONNECTED requires tunnel health plus MCP initialize, tools/list, and a harmless tool invocation.

## Diagnostics and repair UX

Add a GT diagnostics screen/action that is safe by default:
- Diagnostics: read-only checks for app version, permissions, accessibility service, Linux/PRoot availability, local MCP health, port ownership, tunnel client version, profile validity, DNS/HTTPS reachability, last successful protocol probe, and recent redacted errors.
- Repair: separate explicit action, scoped only to GT-owned files/processes. It first creates a backup, displays a change plan, checks that no protected process/resource is targeted, then applies idempotent repairs and verifies them. If verification fails, restore the backup and previous GT state.
- Never kill a process based on substring matching. Verify PID ownership using exact executable/profile arguments and GT-owned PID metadata.
- Never reset all app data or touch unrelated tunnels as an automatic repair step.

## Implementation gates

1. Repository and source audit: map every existing subsystem, build flavors, package ID, signing/update path, and CI workflow.
2. Branding and build identity decision: verify in-place update constraints before changing application ID or signing.
3. Full Buddy baseline build: prove the untouched baseline builds before modifications.
4. GT branding pass: update user-facing identity while preserving behavior; add regression tests.
5. Codex/ChatGPT in-app path: validate sign-in, chat, streaming, voice, and persistence on device.
6. GT MCP/tunnel path: read-only PRoot preflight first; then test official tunnel client in isolated GT profile.
7. Diagnostics and guarded repair implementation with fault-injection tests.
8. Device acceptance: verify original features, permissions, reboot recovery, tunnel isolation, and rollback on a physical Android device.
9. Release gate: no APK is called ready until functional UI, original baseline feature checks, ChatGPT path, and required tunnel protocol checks pass.

## Current known limitation

The previously delivered Jiti APK is only a minimal independent foundation and is not a functional GT build. It must not be presented as a completed app or used as evidence that the requested integration works.
