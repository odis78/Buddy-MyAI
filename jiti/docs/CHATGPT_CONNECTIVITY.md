# ChatGPT connectivity and compatibility

Audit date: 2026-11-30.

## Supported paths

### ChatGPT custom MCP connection

The intended integration is a remote MCP server using Streamable HTTP. ChatGPT custom MCP connections are configured from the supported ChatGPT web interface, not directly from the ChatGPT mobile app.

Current OpenAI product restrictions documented in the Help Center:
- Custom MCP server connections are not available directly in ChatGPT mobile.
- Full MCP tool access is limited by plan and workspace policy. The current Help Center identifies Business and Enterprise/Edu for full MCP; Pro is limited to read/fetch permissions.
- Therefore, do not claim that a normal Free-plan ChatGPT Android session can directly call Jiti's phone-control tools through a custom MCP connector.

For authenticated custom MCP servers, implement the MCP OAuth 2.1 authorization contract. A static bearer token is useful for local development and controlled tunnel testing, but it is not the production ChatGPT custom-app authorization design.

### OpenAI API / Responses API

A separate optional adapter can call the Responses API with a remote MCP server URL or a Secure MCP Tunnel `tunnel_id`. This is an API integration operated by Jiti, not the same thing as connecting the user's existing ChatGPT mobile conversation to the phone. API usage is billed separately and requires the user's own OpenAI API credentials and billing setup.

### Local development

The initial gateway uses a local bearer token and binds to `127.0.0.1`. It is not directly reachable from ChatGPT over the internet. A reviewed outbound tunnel or a supported Secure MCP Tunnel flow is required for remote access.

## Architecture consequence

Jiti will keep the model connector separate from the on-device capability host:

- `McpGateway`: stable MCP tool surface.
- `ChatGPTWebConnector`: remote custom MCP OAuth integration, where the user's ChatGPT plan and client support it.
- `ResponsesApiConnector`: optional API integration, disabled until explicitly configured with the user's own API credentials.
- `LocalMcpClient`: local diagnostics and development client.

The device-control implementation must not depend on either connector. This keeps Jiti usable with other MCP clients and prevents API billing or ChatGPT plan restrictions from contaminating the Android capability layer.

## Non-negotiable network rules

- Do not expose ADB, SSH or raw terminal ports publicly.
- Publish only the MCP endpoint through the tunnel.
- Keep the local MCP listener on loopback.
- Use OAuth 2.1 for a ChatGPT custom MCP app.
- Rotate and revoke credentials; never store them in Git.
- Confirm initialization, tool discovery and a real harmless tool call before showing CONNECTED.
- A tunnel being online is not proof that MCP is healthy.

## References

- OpenAI Help Center: https://help.openai.com/en/articles/12584461-connecting-custom-mcp-servers-in-chatgpt
- OpenAI API guide: https://developers.openai.com/api/docs/guides/tools-connectors-mcp
- MCP TypeScript SDK: https://ts.sdk.modelcontextprotocol.io/server
