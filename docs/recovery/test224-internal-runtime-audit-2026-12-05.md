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
