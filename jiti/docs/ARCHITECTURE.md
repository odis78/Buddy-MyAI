# Jiti architecture

## Product boundary

ChatGPT is the reasoning and planning layer. Jiti is the on-device capability host. A tool call crosses a narrow authenticated gateway, is checked against a capability policy, and is dispatched to an Android or terminal adapter.

The ChatGPT integration is not assumed to be available in every ChatGPT client or plan. The primary integration target is a supported ChatGPT remote MCP connector. An optional OpenAI API client may be added later as a separate adapter; it must not be coupled to the MCP transport.

## Layers

1. **ChatGPT connector**: remote MCP client supported by the selected ChatGPT surface.
2. **Jiti MCP gateway**: Streamable HTTP, authentication, request limits, tool registry and audit events.
3. **Policy engine**: per-tool permissions, user approval, deny-by-default behavior and cancellation.
4. **Capability adapters**:
   - Android Accessibility service for visible UI interaction.
   - Android intents and package APIs for supported application operations.
   - Shizuku/ADB adapter where the user has explicitly granted the corresponding authority.
   - Termux integration through its supported RUN_COMMAND mechanism and user-granted permissions.
   - Jiti-managed Linux environment, if separately provisioned.
5. **Tunnel supervisor**: tunnel process lifecycle, health checks, reconnect and status.
6. **Agent coordinator**: bounded subagent tasks, isolated workspaces, read-only defaults and explicit delegation policy.
7. **Updater**: signed APK verification and Android package-manager installation flow.

## Network boundary

The MCP process must bind to loopback by default. Remote access is provided only through a separately authenticated outbound tunnel. Never expose ADB, SSH, Termux shell, or an unrestricted command endpoint to the public internet.

A single public-facing MCP endpoint is preferred. Internal adapters communicate over loopback or app-private IPC. Port numbers are configuration, not security controls.

## Tool execution lifecycle

1. Validate MCP method, schema, request size and authentication.
2. Resolve the requested tool from an allow-listed registry.
3. Check current capability grants and policy.
4. Require interactive approval for high-impact actions.
5. Execute with bounded time, output size and cancellation.
6. Record outcome without storing secrets or screen content unnecessarily.
7. Return structured success/failure and current state.

## Subagents

Subagents are task workers, not independent authorities. The coordinator assigns a scoped task, a limited tool set, a deadline and a resource budget. Workers cannot grant permissions, change policy, access secrets, or launch additional workers unless the coordinator explicitly delegates that capability.

## Isolation

The Jiti Android project is built from `jiti/android` and uses `com.jiti.assistant`. Jiti-specific code, configuration, state, ports, signing and release metadata remain under the Jiti namespace. Existing Buddy files are treated as read-only reference material until individual components have been audited and reimplemented or deliberately adapted with license notices.
