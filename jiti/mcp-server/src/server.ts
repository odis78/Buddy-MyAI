import { timingSafeEqual } from "node:crypto";
import express, { type Request, type Response, type NextFunction } from "express";
import { McpServer } from "@modelcontextprotocol/sdk/server/mcp.js";
import { StreamableHTTPServerTransport } from "@modelcontextprotocol/sdk/server/streamableHttp.js";

const HOST = process.env.JITI_MCP_HOST ?? "127.0.0.1";
const PORT = Number.parseInt(process.env.JITI_MCP_PORT ?? "18000", 10);

if (HOST !== "127.0.0.1" && HOST !== "::1") {
  throw new Error("JITI_MCP_HOST must be a loopback address (127.0.0.1 or ::1)");
}
const TOKEN = process.env.JITI_MCP_TOKEN ?? "";

if (!Number.isInteger(PORT) || PORT < 1024 || PORT > 65535) {
  throw new Error("JITI_MCP_PORT must be an integer between 1024 and 65535");
}
if (TOKEN.length < 32) {
  throw new Error("JITI_MCP_TOKEN must contain at least 32 characters");
}

function safeTokenEqual(actual: string, expected: string): boolean {
  const a = Buffer.from(actual);
  const b = Buffer.from(expected);
  return a.length === b.length && timingSafeEqual(a, b);
}

function authenticate(req: Request, res: Response, next: NextFunction): void {
  const supplied = req.header("x-jiti-bridge-token") ?? "";
  if (!safeTokenEqual(supplied, TOKEN)) {
    res.status(401).json({ error: "unauthorized" });
    return;
  }
  next();
}

function isWithinJsonBudget(
  value: unknown,
  budget: { nodes: number } = { nodes: 0 },
  depth = 0
): boolean {
  budget.nodes += 1;
  if (budget.nodes > 2048 || depth > 16) return false;
  if (typeof value === "string") return value.length <= 16_384;
  if (Array.isArray(value)) {
    return value.length <= 16 && value.every((item) => isWithinJsonBudget(item, budget, depth + 1));
  }
  if (value !== null && typeof value === "object") {
    const entries = Object.entries(value);
    return entries.length <= 128 && entries.every(
      ([key, item]) => key.length <= 256 && isWithinJsonBudget(item, budget, depth + 1)
    );
  }
  return true;
}

function createMcpServer(): McpServer {
  const server = new McpServer({
    name: "jiti-mcp-gateway",
    version: "0.1.0"
  });

  server.tool(
    "jiti_status",
    "Return the current Jiti gateway status. This tool does not control the phone.",
    {},
    async () => ({
      content: [{
        type: "text",
        text: JSON.stringify({
          application: "Jiti",
          gateway: "ready",
          capabilityLevel: "status-only",
          phoneControl: "not-yet-enabled",
          timestamp: new Date().toISOString()
        })
      }]
    })
  );

  return server;
}

const app = express();
let gatewayReady = false;
app.disable("x-powered-by");
app.use(express.json({ limit: "64kb" }));

// Liveness only: confirms the HTTP process is responding.
app.get("/healthz", (_req, res) => {
  res.json({ service: "jiti-mcp-gateway", status: "alive" });
});

// Readiness means the local listener successfully bound. It does not claim
// that an OpenAI tunnel or remote MCP connection is established.
app.get("/readyz", (_req, res) => {
  if (!gatewayReady) {
    res.status(503).json({ service: "jiti-mcp-gateway", status: "not_ready" });
    return;
  }
  res.json({ service: "jiti-mcp-gateway", status: "ready", scope: "local_gateway_only" });
});

app.get("/mcp", (_req, res) => {
  res.setHeader("Allow", "POST");
  res.status(405).json({ error: "method_not_allowed" });
});

app.delete("/mcp", (_req, res) => {
  res.setHeader("Allow", "POST");
  res.status(405).json({ error: "method_not_allowed" });
});

app.post("/mcp", authenticate, async (req, res) => {
  if (!isWithinJsonBudget(req.body)) {
    res.status(413).json({ error: "request_complexity_limit_exceeded" });
    return;
  }

  const server = createMcpServer();
  // The SDK uses undefined to disable sessions. Its current declaration omits
  // undefined from this optional property, so isolate the compatibility cast here.
  const transportOptions = {
    sessionIdGenerator: undefined
  } as unknown as ConstructorParameters<typeof StreamableHTTPServerTransport>[0];
  const transport = new StreamableHTTPServerTransport(transportOptions);

  try {
    await server.connect(transport);
    await transport.handleRequest(req, res, req.body);
  } catch (error) {
    if (!res.headersSent) {
      res.status(500).json({ error: "mcp_request_failed" });
    }
    // Do not log raw SDK/network errors: they may contain request metadata.
    process.stderr.write("MCP request failed; details suppressed to protect request data.\n");
  }
});

app.use((error: unknown, _req: Request, res: Response, next: NextFunction) => {
  if (res.headersSent) {
    next(error);
    return;
  }
  const status = typeof error === "object" && error !== null && "status" in error
    ? (error as { status?: unknown }).status
    : undefined;
  if (status === 413) {
    res.status(413).json({ error: "request_too_large" });
    return;
  }
  res.status(400).json({ error: "invalid_request" });
});

const listener = app.listen(PORT, HOST, () => {
  gatewayReady = true;
  process.stdout.write(`Jiti MCP gateway listening on http://${HOST}:${PORT}/mcp\\n`);
});
listener.on("close", () => {
  gatewayReady = false;
});
