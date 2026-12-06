# Test224 installed working checkpoint

- Checkpoint label: `TEST224-INSTALLED-GOOD-2026-12-06`
- User-confirmed status: current installed Test224 is the known-good working version and must remain untouched.
- Android package: `app.buddy.myai.gt.test224`
- Version name: `2.3.24-GT.2-test224`
- Version code: `224`
- Device baseline: Infinix NOTE 30 Pro (X678B), Android 14.
- Repository: `odis78/Buddy-MyAI`
- Source anchor commit: `8de6185c8d1cfa602aeb276059e4d16d765fbb0a`
- Dedicated recovery branch: `checkpoint/test224-installed-known-good-20261206`

## Preservation rules

1. Do not update, uninstall, reinstall, reset, or otherwise modify the installed Test224 as part of later development without explicit user approval.
2. All future fixes are additive and isolated on separate branches.
3. Test future APKs separately where possible. If package identity forces an in-place update, first verify signing identity and prepare a recoverable APK/data plan; obtain explicit approval before installation.
4. If a candidate fails, return to this checkpoint rather than modifying the known-good baseline.
5. Preserve REA, Bridge/DroidMCP tunnel configuration, and all existing runtime data. No destructive cleanup or service restart without explicit approval.

## Verification limits at checkpoint creation

- The installed package/version identity is recorded from the latest device audit context.
- The exact installed APK bytes and SHA-256 have not yet been exported from the phone and independently fingerprinted.
- The source anchor is a repository recovery commit, not yet proven byte-for-byte identical to the installed APK.
- This checkpoint therefore preserves the source recovery point and records the known-good installed version; binary-level archival remains a separate read-only/backup task.

## Baseline runtime notes

- REA was previously verified healthy with 207 tools and 6 prompts.
- Phone MCP endpoint handshake was previously verified independently, but Codex agent-level tool delivery and actual read_screen through the agent remain unproven.
- Internal `/root/bridge` and `/root/droidmcp` were absent in the latest runtime audit; do not mark them as installed.
