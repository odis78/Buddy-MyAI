# Buddy-MyAI autonomous build plan (2026-11-29)

## Scope and non-negotiable architecture

- Target repository: `odis78/Buddy-MyAI` (the user's fork).
- Keep protected checkpoints and existing Test220 rollback baseline untouched.
- The target REA is the original full `rea-agents` 6.5.0 package running inside Buddy's Alpine/PRoot Linux. Do not substitute or start the historical Android-adapted REA implementation from this fork.
- Keep Bridge 0.1.3 and read-only DroidMCP-Filesystem 0.4.0 as separate managed services in Buddy Linux. Termux is not the target runtime.
- Tunnel Client 0.0.19 remains the pinned Linux ARM64 runtime. Buddy MCP endpoint and service ports must be identity-owned and conflict-checked.

## Located REA guide/workflow

The upstream REA 6.5.0 source is pinned to tag `rea-agents-6.5.0`, commit `3b79af28e80785afce9f5998d8f03289402a1847`.

Verified upstream guide file at that exact commit:

- Source-of-truth skill: `.agents/skills/reverse-engineer-anything/SKILL.md`
- Its references: `.agents/skills/reverse-engineer-anything/references/` (including `connection-and-recovery.md`)
- The package's `scripts/generate-skill-metadata.mjs` generates the publishable copy under `skills/reverse-engineer-anything/`; `package.json` explicitly includes `skills` in the npm tarball.
- `docs/installation.md`
- `docs/mcp-prompts.md`
- `docs/mcp-contracts.md`

The bundled agent workflow is named `reverse-engineer-anything`. The installation guide says normal `rea setup` installs the package-matched workflow by default; `--skill=false` omits it. The standalone skills.sh route (`npx skills add morluto/rea --skill reverse-engineer-anything`) is not equivalent to installing the MCP server and may select newer repository instructions. For this build, use the workflow bundled with the exact 6.5.0 package, not unpinned `main`.

Source links:

- https://github.com/morluto/rea/tree/3b79af28e80785afce9f5998d8f03289402a1847
- https://github.com/morluto/rea/blob/3b79af28e80785afce9f5998d8f03289402a1847/.agents/skills/reverse-engineer-anything/SKILL.md
- https://github.com/morluto/rea/blob/3b79af28e80785afce9f5998d8f03289402a1847/docs/installation.md
- https://github.com/morluto/rea/blob/3b79af28e80785afce9f5998d8f03289402a1847/docs/mcp-prompts.md
- https://github.com/morluto/rea/blob/3b79af28e80785afce9f5998d8f03289402a1847/docs/mcp-contracts.md

Important: the user's `/root/.buddy/GUIDE.md` (58 KB) was observed in the earlier device audit, but its identity as the upstream REA workflow has not been established. Do not overwrite or rename it. Compare its digest and content against the pinned bundled workflow before deciding whether it is the REA guide.

## Existing Test227 evidence

Branch `work/buddy-myai-test227-no-jvm-runtime-20261129` currently points to commit `c01bfef1e30b7c6e8b88570f01e58e911597574d` (`Assert Alpine runtime has no Java dependency`). Its workflow `.github/workflows/test227.yml`:

- pins REA package `rea-agents@6.5.0` and verifies the Alpine ARM64 doctor/tool probe;
- pins the original REA source clone to the commit above;
- packages Bridge 0.1.3 and DroidMCP 0.4.0 payloads with SHA-256 checks;
- builds the Tunnel Client 0.0.19 ARM64 binary;
- builds Test227 APK identity `app.buddy.myai.gt.test227`, version `2.3.27-JITI-test`, versionCode 227;
- asserts Java is absent from the Alpine runtime.

At audit time, the commit status list and workflow-run list were both empty. Therefore no CI pass is established by this audit. The workflow file exists, but its tests have not been proven to have run.

## Required engineering fixes before candidate APK

1. Separate installed runtime readiness from source-checkout/Git health. A missing `.git`, failed `git fsck`, or missing source checkout must never mark a healthy installed `/root/rea` runtime as absent or trigger an automatic reinstall. Implemented in the isolated Test227 branch: `isReady()` no longer tests `/root/rea-source/.git` or runs `git rev-parse`; `RuntimeProcessLauncher` now starts the REA MCP process with `/root/rea` as its working directory. Bridge still uses the source checkout as its project root, so its health remains a separate concern.
2. Pin and verify the REA package tarball and source tree independently. The Test227 installer now takes `package-lock.json` from the exact pinned source commit, verifies source `HEAD`, runs `git fsck --full`, checks clean status, and uses `npm ci --omit=dev` rather than a floating `npm install`. The CI job performs the same lockfile-backed install and records the lockfile digest. A separate verified recovery bundle is still outstanding. Never copy a live or damaged `.git` directory as a repair strategy.
3. Install the matching 6.5.0 bundled `reverse-engineer-anything` workflow and its required references into Buddy's agent skill location. The isolated Test227 branch now installs the package-generated `skills/reverse-engineer-anything` tree to `/root/.agents/skills/reverse-engineer-anything` with a staged rename and retains a prior copy as a backup. CI checks the package contents and the install path. Runtime diagnostics still need to expose the installed skill version/path. Do not fetch `main` at runtime.
4. Serialize runtime installation with an exclusive lock and transaction manifest. Detect stale/interrupted staging safely. Never start a second install while one is active. Preserve backups until explicit validation and rollback windows pass.
5. Make publication transactional: stage all payloads, verify hashes and health, then atomically switch the active runtime. On failure, retain the previous known-good runtime and report the exact stage/backup paths.
6. Keep Bridge and DroidMCP lifecycle independent from REA. Bridge must have stable identity and health checks; DroidMCP must remain read-only, with write/delete/move/copy unavailable.
7. Validate MCP end-to-end, not by TCP port alone: initialize, tools/list, and at least one safe real tool call for each server. Bind health to the expected process/config identity, not merely an open port.
8. Prevent cross-variant port collisions. Test226/Test227 both used 8766 in prior source audit; enforce a single active owner or distinct configured ports and verify PID/process identity.
9. Preserve Test220 and existing release/checkpoint branches. Build candidates only on isolated work branches; do not merge or publish a release as part of validation.

## Acceptance gates

- Source contract and protected-file diff checks pass.
- REA package tarball digest and pinned source commit match.
- Alpine ARM64 runtime works without Java; Node/npm prerequisites are explicit and bounded.
- REA doctor is healthy and reports the expected 207/207 tools and 6/6 prompts for the pinned 6.5.0 package; MCP initialize and tools/list succeed.
- The bundled 6.5.0 skill and references are installed and digest-verified.
- Bridge 0.1.3 and DroidMCP 0.4.0 pass stdio initialize/tools/list and safe fixture calls; traversal blocks symlink escape and DroidMCP write operations are not exposed.
- Tunnel Client ARM64 binary matches the pinned digest and has no dynamic interpreter dependency.
- Installer concurrency, interrupted-stage recovery, runtime/Git independence, rollback, and port-owner identity have automated tests.
- APK package/version/signature and embedded payload digests verify.
- CI run is completed successfully on the exact candidate commit; artifacts and SHA-256 are retained.
- Device validation is a separate gate: install over a disposable candidate slot, verify cold start/reboot recovery and actual ChatGPT↔Buddy response delivery without disturbing Test220.

## Current blockers / facts not to paper over

- `/root/rea-source` was reported with many missing blobs, `FSCK_EXIT=10`, and `git status` failed with `fatal: bad object HEAD`. This is a damaged source checkout, not proof that the installed `/root/rea` runtime is damaged.
- Buddy Linux storage was at 99% used with about 3.2 GB free, and an npm/Frida installation was previously observed active. Do not launch another package install or delete staging/backups blindly.
- Multiple historical staging and backup directories exist. They need a manifest/content inventory before any cleanup.
- A previous Test227 static audit found the runtime readiness check coupled to `/root/rea-source/.git`; this is a release-blocking design issue until corrected and tested.

## Execution order

1. Finish static source audit on the isolated GitHub branch; do not modify device runtime.
2. Add focused regression tests for runtime/Git independence, install locking, interrupted transactions, ownership-aware ports and skill installation.
3. Fix implementation and run targeted tests, full unit tests, Android build and Alpine ARM64 integration workflow.
4. Dispatch CI on the exact commit, inspect every job/log/artifact and record checksums.
5. Only after all CI gates pass, prepare a device-validation candidate. Keep Test220 untouched.

Status: pinned upstream workflow located; isolated Test227 branch now contains Git-independent REA runtime readiness, the pinned workflow installation, the REA MCP working-directory correction, and lockfile-backed deterministic dependency installation with source fsck/clean-status checks. Static CI assertions were added. The latest Alpine CI run is being used to diagnose package/install failures; APK build and device validation remain outstanding.