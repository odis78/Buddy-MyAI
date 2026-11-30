# Jiti development status

Date: 2026-11-30

## Confirmed

- Dedicated branch created: `feature/jiti-chatgpt-core`.
- Branch base: `work/buddy-myai-2.3.19-JITI-token-rotation`.
- Base commit: `f774238260354787e9666a0279fed8f7c0fe935c`.
- Existing Buddy working branch was not modified.
- All new Jiti files are under `jiti/`.
- Independent Android application ID: `com.jiti.assistant`.
- MCP gateway scaffold registers only `jiti_status`.
- Gateway defaults to loopback and requires a development bearer token.
- Production ChatGPT custom MCP authentication and tunnel transport are not implemented.

## Not yet verified

- Android Gradle build.
- TypeScript dependency installation and typecheck.
- MCP initialize / tools/list / tools/call against a live client.
- ChatGPT custom MCP OAuth connection.
- Tunnel startup, reconnect and end-to-end remote access.
- Android Accessibility, Shizuku, ADB and Termux adapters.
- APK signing, update and rollback behavior.

## Next implementation order

1. Add CI and compile/typecheck the isolated modules.
2. Implement OAuth-compatible MCP auth and per-tool authorization metadata.
3. Add a tunnel adapter and lifecycle health checks.
4. Implement Android permission inventory and capability registry.
5. Add read-only device status and screenshot tools.
6. Add terminal access behind explicit, scoped approvals.
7. Add bounded subagent coordination.
8. Add signed update manifests and in-place APK update validation.
