# Buddy Pre-Release Test Suite

This workflow is a mandatory release gate for the isolated Test227 candidate. A green APK build alone is not a release approval.

## Gate stages

1. **Source and configuration contract**
   - Test227 package/version identity and isolated MCP port.
   - Pinned Tunnel Client, original REA 6.5.0 package lock and source commit.
   - Required phone-control tools and MCP readiness contract.
   - No accidental reintroduction of the shared legacy port.

2. **Runtime architecture audit**
   - One \`RuntimeSupervisor\` implementation, with distinct REA, Bridge and DroidMCP supervisor instances.
   - Exact child-process ownership and conservative PID-file handling.
   - Legacy-port conflict checks and serialized helper recovery.
   - Runtime readiness independent from Git metadata in \`/root/rea-source\`.

3. **Original REA and helper protocol smoke**
   - Install the original \`rea-agents@6.5.0\` npm package in Alpine ARM64, without a JVM.
   - Verify the bundled \`reverse-engineer-anything\` skill and its recovery reference.
   - Run the REA doctor and live 207-tool MCP probe.
   - Clone the pinned REA source tag/commit separately and require \`git fsck --full\` plus a clean worktree.
   - Start Bridge 0.1.3 and read-only DroidMCP 0.4.0 over stdio; send \`initialize\`, \`tools/list\`, and real \`tools/call\` requests.
   - Verify approval gates, read-only restrictions, path traversal, secret-file and symlink protections.

4. **APK build and package audit**
   - Run Android unit tests.
   - Build the isolated Test227 APK.
   - Verify package/version identity, APK signature, ARM64 Tunnel Client, original REA tarball, lockfile, probe and helper assets by SHA-256.
   - Reject unexpected legacy native payloads.

5. **Android ARM64 emulator smoke**
   - Boot a clean Android 35 ARM64 AVD.
   - Install and launch the APK.
   - Start BuddyRuntimeService and require a live PRoot/Linux process.
   - Preserve logcat, service and process diagnostics on failure.

6. **Final release gate**
   - The report records each mandatory job result.
   - Any failed, cancelled, skipped or unavailable mandatory stage blocks the release gate.
   - A build artifact is a test candidate, not an instruction to install it on the user's phone.

## What CI cannot honestly simulate without credentials

The local CI smoke tests exercise REA, Bridge and DroidMCP directly and verify actual MCP tool calls and responses. A true external Tunnel Client control-plane connection, authenticated ChatGPT-side \`initialize\`/\`tools/list\`, and proof that a remote ChatGPT client accepted a phone-tool response require valid tunnel credentials and a reachable external control plane. CI must report this as **not verified / acceptance test required**, never silently label it passed.

## Release rule

Only a completed workflow with every mandatory job \`success\`, plus a separate credential-backed end-to-end acceptance test, qualifies as release-ready. A failed test must be fixed and rerun before a new candidate can be considered.
