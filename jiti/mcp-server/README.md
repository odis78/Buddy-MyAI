# Jiti MCP gateway

The first gateway milestone exposes only a non-sensitive status tool. It binds to loopback by default and requires a bearer token. No shell, ADB, Termux or phone-control tool is registered yet.

## Run locally

```bash
npm install
JITI_MCP_TOKEN="$(openssl rand -hex 32)" npm run dev
```

The listener defaults to `127.0.0.1:18000`. Set `JITI_MCP_HOST` only for a deliberate deployment with a separately reviewed network boundary.

This local development server is not yet a production remote MCP deployment.
