# ChatGPT connectivity and compatibility

## Supported paths

### ChatGPT custom MCP connection

The intended app integration is a remote MCP server using Streamable HTTP. ChatGPT custom MCP connections are configured from the supported ChatGPT web interface. OpenAI's current help documentation says custom MCP connections are not available directly in the ChatGPT mobile app. Availability and tool permissions also vary by plan and workspace policy.

For authenticated custom MCP servers, implement the MCP OAuth 2.1 authorization contract. A static bearer token is useful for local development and controlled tunnel testing, but it is not the production ChatGPT custom-app authorization design.

### OpenAI API / Responses API

A separate optional adapter can call the Responses API with a remote MCP server URL or a Secure MCP Tunnel `tunnel_id`. This is an API integration operated by Jiti, not the same thing as connecting the user's existing ChatGPT mobile conversation to the phone. It may incur API usage charges and requires the user's own API credentials.

### Local development

The initial gateway uses a local bearer token and binds to `127.0.0.1`. It is not directly reachable from ChatGPT over the internet. A reviewed outbound tunnel or a supported Secure MCP Tunnel flow is required for remote access.

## Non-negotiable network rules

- Do not expose ADB, SSH or raw terminal ports publicly.
- Publish only the MCP endpoint through the tunnel.
- Keep the local MCP listener on loopback.
- Use OAuth 2.1 for a ChatGPT custom MCP app.
- Rotate and revoke credentials; never store them in Git.
- Confirm initialization, tool discovery and a real harmless tool call before showing CONNECTED.
- A tunnel being online is not proof that MCP is healthy.

## References

- OpenAI Help Center: Connecting custom MCP servers in ChatGPT.
- OpenAI API guide: MCP servers and Secure MCP Tunnel.
- MCP TypeScript SDK: stateless Streamable HTTP server example.
