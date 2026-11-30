# Jiti development status

Date: 2026-11-30

## Confirmed

- Dedicated branch: `feature/jiti-chatgpt-core`.
- Branch base: `work/buddy-myai-2.3.19-JITI-token-rotation`.
- Base commit: `f774238260354787e9666a0279fed8f7c0fe935c`.
- Existing Buddy working branch and `main` were not modified.
- Diff from the baseline contains only new Jiti files and the Jiti-specific CI workflow; no existing Buddy files are changed.
- All Jiti application, gateway, tunnel and documentation files are under `jiti/`.
- Independent Android application ID: `com.jiti.assistant`.
- The MCP gateway registers only the harmless `jiti_status` tool and rejects non-loopback bind addresses.
- Gateway now separates `/healthz` liveness from `/readyz` local-listener readiness; the latter explicitly reports `local_gateway_only` and does not imply a remote tunnel is connected.
- Gateway defaults to loopback and requires a private `X-Jiti-Bridge-Token` for the local tunnel-client-to-gateway hop.
- The local bridge token is separate from the MCP `Authorization` header reserved for future ChatGPT OAuth.
- Stateless Streamable HTTP creates a fresh MCP server/transport per request.
- A race-safe port-binding helper is present.
- The original Buddy source was audited for MCP, phone tools, SSH, Tailscale, Linux, subagents and update behavior.
- Observed Buddy constants: MCP 8766, SSH 8767. A 8765 documentation discrepancy is recorded for further tracing.
- Official OpenAI Secure MCP Tunnel client is the selected transport; Jiti will not reimplement its queue protocol.
- Latest checked release is v0.0.21 (2026-11-30), with a published Linux ARM64 full CLI and narrow runtime.
- The full CLI is selected for initial PRoot compatibility testing because the narrow runtime omits doctor and profile-management commands.
- Official Android/Termux troubleshooting documents a cgo-disabled Linux DNS resolver risk when PRoot `/etc/resolv.conf` is missing; this is a known risk, not yet a confirmed device failure.
- A read-only Jiti PRoot preflight script has been added; it does not install binaries, start tunnels, change DNS or read credentials.
- Linux ARM64 tunnel-client distributions exist, but execution inside the target Android PRoot image remains unverified.
- Current ChatGPT client/plan restrictions and the distinction between ChatGPT custom MCP and Responses API are documented.

## Validation state

- GitHub branch and diff verified: all Jiti changes are additive; no pre-existing files were modified.
- Local source checkout/build attempt was blocked because this execution environment could not resolve github.com. No local build result is claimed.
- GitHub Actions gateway job passed TypeScript typecheck, compilation and the integration test for token rejection, MCP initialize, tools/list, status call, oversized JSON structures and oversized batches at commit `e57a408b513c0c053f50fc216d11d66ab3f67d87`.
- Dependency installation at that commit reported zero known vulnerabilities after upgrading the MCP SDK to 1.32.2 and removing the unused direct Zod dependency.
- Android `assembleDebug` completed successfully in CI at commit `4eb43473bd0e6dd62511dcc2a9f3bdd08938bf04`; the Android source has not changed since that build.
- The explicit `npm audit --audit-level=high` gate passed in CI at commit `a08ebb2971b7025c5176a6c38be31118faedf64e`.
- Android `assembleDebug` and the seven-day artifact upload passed in CI at commit `1664e7da2d7f6a46842dce9b1b4d294fe98f09d1`.
- Retrieved and inspected the CI artifact: debug APK size 6,857,797 bytes; SHA-256 `ec22fdafce26a1bb2edd72aaae6b78d89b9ffec02ef90f048a4e021bfe085d42`.
- No release APK has been signed with a persistent Jiti signing key, installed on the phone or published. The available APK is a debug build with the `.debug` application ID suffix.

## Not yet verified

- Official tunnel-client v0.0.21 release provenance, SHA256 manifest, full Linux ARM64 archive, narrow Linux ARM64 runtime archive, and matching SPDX sidecars were verified successfully in CI at commit `ab4d8b3ab49a099539440be145319efd0faa71d1`.
- The matching Linux AMD64 full CLI passed `--version`, `help quickstart` and `profiles samples list` smoke tests in CI at the same commit.
- The Android PRoot preflight script passed POSIX shell syntax validation in CI at commit `93c987070fb0e791652b6e9128307bc1f0282b6a`.
- Latest complete GitHub Actions run 46438985112 (run #48) passed all three jobs at branch HEAD `c65e80bcdf4847cc4cb670823d3fc183c02f86f8`: gateway hardening (parser errors, request size, non-loopback bind rejection and MCP protocol/auth behavior), Android `assembleDebug` plus artifact upload, and official tunnel-client release verification.
- MCP initialize / tools/list / tools/call against a real external tunnel client (automated gateway integration tests pass; live external client remains untested).
- Official tunnel-client v0.0.21 execution inside the target Android PRoot environment.
- Live Termux/PRoot preflight. The connected Termux diagnostic bridge currently returns HTTP 429; no phone, Termux process, resolver file or existing tunnel configuration was changed.
- ChatGPT custom MCP OAuth connection and workspace association.
- End-to-end tunnel health and remote tool call.
- Android Accessibility, Shizuku, ADB and Termux adapters.
- APK signing, update and rollback behavior.
- Latest readiness endpoint implementation and regression tests are awaiting the newest GitHub Actions run; do not claim these new tests passed until that run completes.

## Next implementation order

1. CI is fully green at run #48 / commit `c65e80bcdf4847cc4cb670823d3fc183c02f86f8` (all three jobs passed).
2. When the read-only Termux diagnostic bridge is reachable again, run `sh jiti/tunnel/preflight.sh` in the intended Jiti PRoot environment; do not alter existing tunnel profiles or DNS.
3. Use the official full CLI to validate a Jiti-only profile and test the pinned v0.0.21 ARM64 binary; only then implement the supervisor and OAuth-compatible MCP authorization metadata.
4. Add the Jiti tunnel supervisor and health proof state machine.
5. Implement Android permission inventory and capability registry.
6. Add read-only device status and screenshot tools.
7. Add terminal access behind explicit, scoped approvals.
8. Add bounded subagent coordination.
9. Add signed update manifests and in-place APK update validation.

## Latest incremental work

- Added explicit local gateway readiness semantics: `/healthz` reports process liveness; `/readyz` becomes ready only after the listener binds and returns `scope: local_gateway_only`.
- Added integration assertions for both endpoints and documented that neither proves OpenAI tunnel connectivity.
- Kept the MCP tool catalog status-only and retained loopback-only binding.
- CI runs #51-#53 were triggered by these changes; the newest run is #53 for commit `e0d5565250600f1522e3fb434ecf4ea09638e734` and is queued at the time of this status update.
- The Termux diagnostic bridge remains unavailable with HTTP 429; no existing phone or tunnel state was changed.
