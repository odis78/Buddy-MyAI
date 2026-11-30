# Jiti Secure MCP Tunnel design

## Decision

Use the official OpenAI `openai/tunnel-client`. Do not reimplement its queue/polling protocol or create a competing tunnel protocol.

Official repository: https://github.com/openai/tunnel-client

## Version and artifact pin

As checked on 2026-11-30, the latest published release is **v0.0.21**, tag commit:

`714f2d67844b660af25754f1d19b0360b346b13b`

Target device architecture is Linux ARM64 (`aarch64`). The corresponding official artifacts are:

- Full CLI: `tunnel-client-v0.0.21-linux-arm64.zip` (26,986,115 bytes).
- Narrow daemon runtime: `tunnel-client-runtime-v0.0.21-linux-arm64.zip` (7,711,876 bytes).
- Cloudflared runtime: `tunnel-client-runtime-cloudflared-v0.0.21-linux-arm64.zip` (25,997,280 bytes).

**Initial compatibility test uses the full CLI**, not the narrow runtime. The narrow runtime intentionally exposes only `run`, flag-based help and version; it does not expose onboarding, doctor, profile-management or admin commands. After a validated profile is generated and the runtime flags are proven, Jiti may switch to the smaller runtime binary. The Cloudflared flavor is not needed for the initial local HTTP MCP topology.

Release assets include `SHA256SUMS.txt`, matching SPDX sidecars and a Sigstore provenance bundle. Before installation, verify the release provenance and the matching archive/SBOM pair. Never download an unpinned `latest` URL into the runtime. Reference: `https://github.com/openai/tunnel-client/releases/tag/v0.0.21`.

## Important Android / PRoot DNS risk

The official troubleshooting guide documents a specific Android failure mode: the stock Linux runtime is built with cgo disabled and can attempt DNS at `[::1]:53` when `/etc/resolv.conf` is missing. Termux's `$PREFIX/etc/resolv.conf` is not automatically read by a Linux binary running inside PRoot. `GODEBUG=netdns=cgo` does not add native resolver support to a cgo-disabled binary.

This is a **known compatibility risk, not a confirmed failure on this device**. Do not patch DNS or copy resolver files blindly. First inspect the target Jiti PRoot's resolver state and run the read-only preflight script:

`sh jiti/tunnel/preflight.sh`

Only after recording the baseline should a separate, Jiti-owned resolver configuration be evaluated. Never modify Termux's resolver or existing tunnel environment as a workaround.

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
official tunnel-client (one Jiti-supervised runtime)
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
- Outbound HTTPS connectivity to `api.openai.com:443` (or an explicitly supported control-plane endpoint).

The runtime API key and tunnel ID are distinct from the user's ChatGPT login. They must be provisioned locally. Never paste secrets into chat or commit them to Git.

## First-run discovery sequence

Use the official full CLI's own help and samples before authoring a config:

1. `tunnel-client --version`
2. `tunnel-client help quickstart`
3. `tunnel-client help samples`
4. `tunnel-client profiles samples list`
5. `tunnel-client profiles samples show sample_mcp_with_dcr`
6. `tunnel-client init` / `profiles add` only after confirming the supported arguments from the installed binary.
7. `tunnel-client doctor --profile <jiti-profile> --explain`

Use a dedicated Jiti config root and profile directory. Do not copy or reuse Buddy/Termux tunnel profiles.

Keep credentials in a private file or protected runtime secret store. The daemon key needs Tunnels Read + Use only. Do not use an Admin key for the long-lived runtime. Avoid environment dumps, command-line key literals, shell history, screenshots, logs and Git commits containing secrets.

## Runtime configuration

The eventual Jiti supervisor will own one dedicated profile and one active tunnel-client process for its tunnel ID. The local MCP binding should use the Jiti loopback endpoint. Use HTTP Streamable transport initially; keep the MCP server and tunnel-client inside the same Linux trust boundary. Configure the private bridge header with the official client's `MCP_EXTRA_HEADERS` / `mcp.extra_headers` mechanism and a `file:/...` secret reference, not a literal key in YAML or command history. The `X-Jiti-Bridge-Token` is sent only to the configured MCP server origin; do not assume it is forwarded to the control plane.

The runtime must use the official CLI's current `help`, `profiles samples`, `doctor` and configuration reference. Do not guess sample names or write YAML from an old schema.

## Android execution test matrix

Run the read-only preflight before any install or daemon start. Then verify:

1. ARM64 ELF architecture and executable permissions.
2. Required dynamic loader / shared-library availability, if any.
3. `tunnel-client --version` and `help quickstart`.
4. `doctor --explain` using a local, secret-free diagnostic profile where possible.
5. `/healthz` and `/readyz` on loopback.
6. MCP `initialize`, `tools/list` and harmless `jiti_status` call through the tunnel.
7. DNS failure behavior, process exit, reconnect and restart.
8. Device reboot restoration only after foreground stability is proven.

The preflight script never reads credentials, installs files, starts a process, changes DNS or alters another tunnel.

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
- Use the official release checksums and signed provenance before installing a binary.
- The tunnel carries MCP payloads through OpenAI infrastructure; tool content and results therefore cross that service boundary.

## OpenAI access constraints

Secure MCP Tunnel is transport, not a ChatGPT subscription entitlement. ChatGPT custom MCP access remains subject to client, plan and workspace restrictions. The ChatGPT mobile app does not directly add custom MCP servers according to current Help Center guidance. Responses API use is a separate API integration and billed separately.

## References

- https://github.com/openai/tunnel-client
- https://github.com/openai/tunnel-client/releases/tag/v0.0.21
- https://github.com/openai/tunnel-client/blob/master/docs/architecture.md
- https://github.com/openai/tunnel-client/blob/master/docs/configuration.md
- https://github.com/openai/tunnel-client/blob/master/docs/troubleshooting.md
- https://developers.openai.com/api/docs/guides/secure-mcp-tunnels
- https://developers.openai.com/api/docs/guides/tools-connectors-mcp
