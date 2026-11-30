# Jiti MCP gateway

The first gateway milestone exposes only a non-sensitive status tool. It binds to loopback by default and requires a private local bridge token in the `X-Jiti-Bridge-Token` header. This token authenticates the local tunnel-client-to-gateway hop; it is deliberately separate from the MCP `Authorization` header reserved for a future ChatGPT OAuth 2.1 flow.

No shell, ADB, Termux or phone-control tool is registered yet.

## Run locally

```bash
npm install
JITI_MCP_TOKEN="$(openssl rand -hex 32)" npm run dev
```

The listener defaults to `127.0.0.1:18000`. `/healthz` is a liveness check; `/readyz` confirms that the local listener successfully bound and reports `scope: local_gateway_only`. Neither endpoint claims that an OpenAI tunnel is connected. The listener rejects non-loopback bind addresses. Do not weaken this boundary.

For the local development test, send `X-Jiti-Bridge-Token: $JITI_MCP_TOKEN`. When integrating the official OpenAI tunnel-client, inject this header from a private environment/file-backed `MCP_EXTRA_HEADERS` configuration. Never put its value in a committed YAML file or logs.

This local development server is not yet a production remote MCP deployment. ChatGPT-facing OAuth metadata, authorization server and per-tool security annotations are not implemented.
