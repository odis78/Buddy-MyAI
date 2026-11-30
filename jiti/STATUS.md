# Jiti development status

Date: 2026-11-30

## Confirmed

- Dedicated branch: `feature/jiti-chatgpt-core`.
- Branch base: `work/buddy-myai-2.3.19-JITI-token-rotation`.
- Base commit: `f774238260354787e9666a0279fed8f7c0fe935c`.
- The existing Buddy working branch and `main` were not modified.
- The branch diff from the baseline contains only new Jiti files and the Jiti-specific CI workflow; no existing Buddy files are changed.
- All Jiti application, gateway, tunnel and documentation files are under `jiti/`.
- Independent Android application ID: `com.jiti.assistant`.
- The MCP gateway registers only the harmless `jiti_status` tool.
- The gateway defaults to loopback and requires a development bearer token.
- Stateless Streamable HTTP uses a fresh MCP server/transport per request.
- A race-safe port-binding helper is present.
- The original Buddy source was audited for MCP, phone tools, SSH, Tailscale, Linux, subagents and update behavior.
- Observed Buddy constants: MCP 8766, SSH 8767. A 8765 documentation discrepancy is recorded for further tracing.
- Production ChatGPT custom MCP OAuth and tunnel transport are not implemented.

## Not yet verified

- Android Gradle build.
- TypeScript dependency installation and typecheck.
- MCP initialize / tools/list / tools/call against a live client.
- GitHub Actions CI result.
- ChatGPT custom MCP OAuth connection.
- Tunnel startup, reconnect and end-to-end remote access.
- Android Accessibility, Shizuku, ADB and Termux adapters.
- APK signing, update and rollback behavior.

## Next implementation order

1. Confirm CI compilation and correct any build errors.
2. Implement OAuth-compatible MCP auth and per-tool authorization metadata.
3. Add a tunnel adapter and lifecycle health checks.
4. Implement Android permission inventory and capability registry.
5. Add read-only device status and screenshot tools.
6. Add terminal access behind explicit, scoped approvals.
7. Add bounded subagent coordination.
8. Add signed update manifests and in-place APK update validation.
