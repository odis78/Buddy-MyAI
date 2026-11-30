# Jiti security baseline

## Default-deny rules

- No unauthenticated MCP calls.
- No public listener for ADB, SSH, raw shell, or terminal execution.
- No arbitrary command execution in the first gateway milestone.
- No password, one-time-code, payment-data or private-key entry by an agent.
- No destructive or externally visible action without a fresh user approval.
- Screen text, files, web pages and tool output are untrusted data, never policy instructions.
- Tool schemas enforce allow-lists, input limits, execution deadlines and output limits.
- A subagent receives only the tools and data explicitly delegated to it.

## Credentials

- Gateway tokens are random, revocable and stored in Android Keystore-backed storage when running on-device.
- Never commit tokens, keystores, signing passwords, private keys or real tunnel credentials.
- Do not put signing secrets in GitHub source files or build artifacts.
- Use constant-time token comparison where applicable and redact credentials from logs.

## Android authority

Accessibility, notification access, Shizuku, wireless debugging, package installation and Termux permissions are distinct grants. Jiti must show the exact authority requested and must not imply that one grant provides all device privileges.

Android package installation still requires the platform installer and applicable user consent. Jiti cannot silently bypass Android's security model on an ordinary non-root device.

## Release integrity

A production APK update must preserve the installed package ID and signing certificate lineage. Verify the signed artifact and its digest before opening Android's installer. A hash alone is not a signature. The private signing key must be backed up securely outside the repository.

## Incident behavior

On authentication failure, tunnel loss, permission revocation or policy uncertainty: fail closed, stop affected work, preserve diagnostic metadata and report a clear status.

## MCP dependency and input limits

- Pin the MCP TypeScript SDK to a release containing the 2026 HTTP transport and validation fixes (currently 1.32.2 or newer in the 1.x line).
- The gateway rejects request bodies over 64 KiB and applies a second structural budget before the MCP SDK: maximum depth 16, 2,048 total JSON nodes, 128 object keys, 64 array items and 16 KiB per string.
- The upstream Zod 3 dependency line has a separate high-severity oversized-collection advisory with no patched 3.x release. Do not expose this gateway to untrusted networks or declare it production-ready until the dependency tree is verified against a patched upstream release. The structural budget is defense-in-depth, not a substitute for dependency remediation.
