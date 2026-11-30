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
- The MCP gateway registers only the harmless `jiti_status` tool.
- Gateway defaults to loopback and requires a private `X-Jiti-Bridge-Token` for the local tunnel-client-to-gateway hop.
- The local bridge token is separate from the MCP `Authorization` header reserved for future ChatGPT OAuth.
- Stateless Streamable HTTP creates a fresh MCP server/transport per request.
- A race-safe port-binding helper is present.
- The original Buddy source was audited for MCP, phone tools, SSH, Tailscale, Linux, subagents and update behavior.
- Observed Buddy constants: MCP 8766, SSH 8767. A 8765 documentation discrepancy is recorded for further tracing.
- Official OpenAI Secure MCP Tunnel client is the preferred tunnel candidate; Jiti will not reimplement its queue protocol.
- Linux ARM64 tunnel-client distributions exist, but execution inside the target Android PRoot image remains unverified.
- Current ChatGPT client/plan restrictions and the distinction between ChatGPT custom MCP and Responses API are documented.

## Validation state

- GitHub branch and diff verified: all Jiti changes are additive; no pre-existing files were modified.
- Local source checkout/build attempt was blocked because this execution environment could not resolve github.com. No local build result is claimed.
- GitHub Actions workflow runs independent TypeScript and Android builds; the gateway job now also runs a Node integration test covering token rejection, MCP initialize, tools/list and the harmless status call. The workflow run result has not yet been verified.
- No APK has been built, signed, installed or released.

## Not yet verified

- Android Gradle build.
- TypeScript dependency installation and typecheck.
- MCP initialize / tools/list / tools/call against a live client (an automated integration test is now committed, pending CI execution).
- Official tunnel-client execution inside the target Android PRoot environment.
- ChatGPT custom MCP OAuth connection and workspace association.
- End-to-end tunnel health and remote tool call.
- Android Accessibility, Shizuku, ADB and Termux adapters.
- APK signing, update and rollback behavior.

## Next implementation order

1. Confirm CI compilation and the new gateway integration test, then correct any build errors.
2. Test the official tunnel-client binary in the target Linux/PRoot environment without touching existing tunnel profiles.
3. Implement OAuth-compatible MCP auth and per-tool authorization metadata.
4. Add the Jiti tunnel supervisor and health proof state machine.
5. Implement Android permission inventory and capability registry.
6. Add read-only device status and screenshot tools.
7. Add terminal access behind explicit, scoped approvals.
8. Add bounded subagent coordination.
9. Add signed update manifests and in-place APK update validation.
