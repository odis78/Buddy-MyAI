# Jiti Secure MCP Tunnel design

## Decision

Use the official OpenAI `openai/tunnel-client` as the first transport candidate. Do not reimplement its polling/response protocol or create a competing tunnel protocol unless a measured compatibility blocker requires it.

Official repository: https://github.com/openai/tunnel-client

## Intended topology

```text
ChatGPT / supported OpenAI product
          |
          | OpenAI-hosted MCP tunnel endpoint
          v
OpenAI Secure MCP Tunnel
          ^
          | outbound HTTPS only
          |
official tunnel-client (one supervised runtime)
          |
          | local HTTP MCP
          v
Jiti MCP Gateway 127.0.0.1:18000/mcp
          |
          v
Jiti policy engine and Android / Termux / Linux adapters
```

The phone does not need an inbound public listener. The tunnel client initiates outbound HTTPS to the OpenAI control plane and forwards requests to the local MCP server.

## Requirements

- A Platform tunnel ID.
- A runtime API key for the tunnel client.
- Platform Tunnels Read + Use permissions for the runtime operator.
- The target ChatGPT workspace must be associated with the tunnel and permit custom MCP connections if ChatGPT connector access is intended.
- A local MCP endpoint reachable by the tunnel client.
- Outbound HTTPS connectivity to the configured OpenAI control-plane endpoint.

The runtime API key and tunnel ID are distinct from the user's ChatGPT login. They must be provisioned locally. Never paste secrets into chat or commit them to Git.

## Android execution target

The device is ARM64. OpenAI publishes Linux ARM64 tunnel-client distributions, but that does not prove a Linux binary will run inside Android or a particular PRoot Alpine image. Before integrating process supervision, test the official binary inside the exact Jiti Linux/PRoot environment and verify:

1. executable format and dynamic-library requirements;
2. `tunnel-client --version` and `help quickstart`;
3. profile validation with `doctor --explain`;
4. `/healthz` and `/readyz` on loopback;
5. successful MCP `initialize`, `tools/list` and harmless `jiti_status` call through the tunnel;
6. restart, reconnect, process exit and device reboot behavior.

Do not assume Termux's native environment and PRoot Alpine have identical binary compatibility.

## Runtime configuration

The eventual Jiti supervisor will own one dedicated profile and one active tunnel-client process for its tunnel ID. The local MCP binding should use the Jiti loopback endpoint. Use HTTP Streamable transport initially; keep the MCP server and tunnel-client inside the same Linux trust boundary.

The runtime must use the official CLI's current `help`, `profiles samples list`, `doctor` and configuration reference. Do not guess sample names or write YAML from an old schema.

## Health and connection state

Never report CONNECTED from a process PID or a tunnel health page alone.

The required connection proof is:

- tunnel process is running;
- `/healthz` is live;
- `/readyz` is ready;
- MCP initialize succeeds;
- tools/list returns the expected Jiti tool catalog;
- a harmless read-only tool call succeeds and returns the expected response.

Record each proof and timestamp separately. On any failure, show DEGRADED or DISCONNECTED and preserve logs with secrets redacted.

## Isolation and safety

- Do not reuse the existing Buddy/Termux tunnel IDs, credentials, config paths or process manager state.
- Do not run multiple tunnel-client instances against one tunnel ID.
- Keep the tunnel-client admin UI and health endpoints on loopback.
- Never expose ADB, SSH, Termux shell or arbitrary command ports.
- Do not delete unknown processes or profiles to recover a port.
- Use the official release checksums and signed provenance where published before installing a binary.
- The tunnel carries MCP payloads through OpenAI infrastructure; tool content and results therefore cross that service boundary.

## OpenAI access constraints

Secure MCP Tunnel is transport, not a ChatGPT subscription entitlement. ChatGPT custom MCP access remains subject to client, plan and workspace restrictions. The ChatGPT mobile app does not directly add custom MCP servers according to current Help Center guidance. Responses API use is a separate API integration and is billed separately.

## References

- https://github.com/openai/tunnel-client
- https://github.com/openai/tunnel-client/blob/master/docs/architecture.md
- https://developers.openai.com/api/docs/guides/secure-mcp-tunnels
- https://developers.openai.com/api/docs/guides/tools-connectors-mcp
