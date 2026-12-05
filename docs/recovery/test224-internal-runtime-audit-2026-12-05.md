# Test224 internal runtime recovery audit

Date: 2026-12-05

## Scope and safety

This is a source-only recovery checkpoint. It does not change `main`, the installed Test220/Test224 apps, Termux, the existing REA installation, or any running tunnel. No APK is installed or deployed by this document.

Recovery branch: `recovery/test224-internal-bridge-droidmcp-20261205`

Base: Codex readiness / BuddyService diagnostics commit `0290de4de506773f527984517d92452a0f39c8a8`.

## Confirmed source findings

The experimental branch `work/autonomous-buddy-from-217-20261128` contains an Android-owned runtime prototype:

- `BuddyRuntimeService` owns foreground service lifecycle, retries, monitors, and the main / Bridge / DroidMCP supervisors.
- `RuntimeProcessLauncher` starts the pinned Tunnel Client as a native Android child process and launches MCP child commands through Buddy's Linux/PRoot helpers.
- `RuntimeSupervisor` owns the exact `Process` handle and checks process liveness plus the Tunnel Client health endpoint.
- `RuntimeHealthProbe` distinguishes local readiness, MCP initialize/discovery + complete tools/list, control-plane polling, and accepted remote response delivery.
- `ReaRuntimeInstaller` stages REA 6.5.0, Bridge 0.1.3, and read-only DroidMCP 0.4.0 inside Buddy's Alpine/PRoot environment.

This is useful reusable work, but it is not safe to copy wholesale into Test224.

## Confirmed blockers before any runtime port

1. **Wrong main tunnel identity default.** The prototype hardcodes `tunnel_6b02e7e420948191a1829df4a5373d20` as its default. The Test224 checkpoint must retain its own configured identity, `tunnel_15bad0275a40c4f8eb80e7baec6e3ce2`. A fallback to the Test220 identity is prohibited.
2. **Existing helper tunnel identities collide.** The prototype hardcodes Bridge `tunnel_6ae28b8f01788191b42901f090964502` and DroidMCP `tunnel_6af1637e86788191aa429d5518d41938`, which are already associated with the existing Termux helper tunnels. Starting duplicate Tunnel Clients with those identities risks competing consumers and duplicate execution. Do not start them.
3. **Legacy port assumptions are not validated for Test224.** The prototype checks / treats ports 39073, 18766, 18767, 18768, 18080, and 44611 as conflict signals. Test224's current MCP listener is 18768. Any future migration must use explicit ownership/identity checks, not a blanket port check that can mistake Test224's own listener for an external conflict.
4. **Installer mutates the Linux rootfs.** `ReaRuntimeInstaller.ensureReady` runs `apk update` and `apk add`, then moves existing `/root/rea`, `/root/rea-source`, `/root/bridge`, and `/root/droidmcp` into a backup directory before replacing them. This is not acceptable as an automatic first-run operation while the current REA and helper directories are protected. A future installer needs a preflight inventory, no-overwrite semantics, verified staging, atomic promotion, explicit rollback, and a user-approved migration window.
5. **The service couples unrelated runtimes.** The prototype starts REA preparation before the main tunnel and can stop/restart its own main supervisor to attach the REA channel. Main ChatGPT connectivity must not be gated on optional REA/helper installation or restarted merely to add optional channels.
6. **Remote-connected state is intentionally stricter than process-ready.** The health probe expects complete MCP discovery and accepted response evidence. This is a useful distinction, but the service must report states accurately and must not display CONNECTED based only on process liveness or `/readyz`.

## Safe reuse candidates

- State machine and exact-process supervisor pattern, after tests for every transition and stop/restart race.
- Loopback-only health parsing and separate readiness / discovery / remote-delivery signals.
- Atomic profile writing and one-shot credential FIFO handling, after reviewing permissions, process cleanup, and failure paths.
- Foreground-service lifecycle pattern, after Android 14+ service-type and background-start validation.

## Required implementation order

1. Keep the existing Test224 Codex/Service diagnostics baseline unchanged.
2. Build a Test224-specific runtime configuration model that reads and preserves the existing Test224 tunnel ID; no old default IDs.
3. Define a single-owner policy for the current Termux main / Bridge / DroidMCP tunnels. Until a migration is explicitly approved and old owners are stopped by the user, the internal runtime must remain in audit-only mode and must not start duplicate tunnel consumers.
4. Make optional REA/Bridge/DroidMCP setup additive and non-destructive. No `apk add`, directory moves, replacement, or deletion until preflight and rollback tests pass.
5. Add unit tests for port ownership, tunnel identity preservation, no-duplicate startup, optional-helper failure isolation, and service stop/restart.
6. Run CI and inspect the resulting APK package name, version code, signing certificate, manifest, and embedded assets. CI success does not establish physical-device behavior.
7. Only then present a verified build checkpoint for user review. Do not install it without separate explicit approval.

## Current outcome

- Source audit completed.
- No runtime source files copied or modified in this recovery branch yet.
- No APK assembled from this recovery branch.
- No phone, Termux, REA, or tunnel state changed.


## Follow-up audit: Codex Remote Control state semantics

Date: 2026-12-05 (follow-up)

### Confirmed source behavior

Inspected `CodexRemote.java` and `linux/codex-remote` at this branch head.

- `CodexRemote.run()` changes the app state to `ACTIVE` on either `BUDDY_READY` **or** a log line containing `next_status=Connected`.
- The shell helper prints `BUDDY_READY` when `codex app-server proxy </dev/null` exits successfully.
- The current readiness test stubs the `codex` executable and treats exit code 0 as success. It verifies timeout, process exit, port validation, and port wiring, but it does not exercise a JSON-RPC initialize exchange, remote pairing, or a successful phone-tool call.
- Consequently, the current signal proves only that the local proxy command returned success. It does not independently prove a fully established Remote Control session or working MCP tool delivery.
- `next_status=Connected` is a stronger signal for the remote-control transport, but it is a separate lifecycle event and must not be conflated with local app-server startup.

### Why no speculative state patch was applied

The existing `pair()` method currently requires `state == ACTIVE`. Simply changing `BUDDY_READY` to `STARTING` would prevent the pairing-code request from being issued and could create a startup deadlock. A correct fix needs an explicit state model that separates at least local server readiness, pairing availability, remote-control connection, and MCP tool health, plus a review of every UI consumer of these states.

### Next implementation gate

Before changing state semantics:

1. Trace every `CodexRemote.state` and `CodexRemote.pair()` consumer in the Android UI.
2. Define backward-compatible state transitions and the exact condition for enabling Pair.
3. Add protocol-level fixtures for successful and failed JSON-RPC initialization, then separate tests for remote pairing and tool delivery.
4. Keep UI labels honest: local process ready must not be shown as remotely connected.

No app runtime, installed APK, phone setting, Termux process, REA directory, or tunnel was changed during this audit.


### Follow-up: Android UI consumers traced

Inspected `SetupActivity.java`, `Prefs.java`, and `BuddyService.java`.

- The setup screen renders a green status dot and the localized `setup_codex_active` label whenever `CodexRemote.state == ACTIVE`.
- The same state gates visibility of the Pair button. The pairing sheet then calls `CodexRemote.pair()`, which sends the `pair` command to the helper and waits for `BUDDY_PAIR` output.
- `BuddyService` schedules `CodexRemote.ensure()` on service startup; the settings toggle also starts/stops the same process.
- This confirms that `ACTIVE` currently combines two different meanings: local app-server readiness (needed to offer pairing) and a remote-control connection. The UI label can therefore overstate the connection state before pairing has completed.
- A minimal rename of the status text alone would reduce the misleading signal, but the robust fix should introduce explicit local-ready / pairing / remotely-connected states while keeping Pair available as soon as the local server is ready. This needs coordinated changes to the enum, UI, pair preconditions, and tests.

No production code changed in this follow-up. The audit document is the only file modified on this recovery branch so far.
