import test from "node:test";
import assert from "node:assert/strict";
import { spawn } from "node:child_process";
import { createServer } from "node:net";

async function freePort() {
  const probe = createServer();
  await new Promise((resolve, reject) => {
    probe.once("error", reject);
    probe.listen(0, "127.0.0.1", () => resolve());
  });
  const address = probe.address();
  if (!address || typeof address === "string") {
    throw new Error("Could not allocate a test port");
  }
  const port = address.port;
  await new Promise((resolve, reject) => {
    probe.close((error) => error ? reject(error) : resolve());
  });
  return port;
}

test("gateway enforces local token and serves stateless MCP tools", async () => {
  const port = await freePort();
  const token = "test-token-that-is-at-least-32-characters-long";
  const child = spawn(process.execPath, ["dist/server.js"], {
    env: {
      ...process.env,
      JITI_MCP_HOST: "127.0.0.1",
      JITI_MCP_PORT: String(port),
      JITI_MCP_TOKEN: token
    },
    stdio: ["ignore", "pipe", "pipe"]
  });

  const base = `http://127.0.0.1:${port}`;
  let stderr = "";
  child.stderr.setEncoding("utf8");
  child.stderr.on("data", (chunk) => { stderr += chunk; });

  const waitForServer = async () => {
    const deadline = Date.now() + 10_000;
    while (Date.now() < deadline) {
      if (child.exitCode !== null) {
        throw new Error(`Gateway exited early: ${stderr}`);
      }
      try {
        const response = await fetch(`${base}/readyz`);
        if (response.ok) return;
      } catch {
        // The child may still be starting.
      }
      await new Promise((resolve) => setTimeout(resolve, 100));
    }
    throw new Error(`Gateway did not become ready: ${stderr}`);
  };

  const rpc = async (id, method, params = {}) => {
    const response = await fetch(`${base}/mcp`, {
      method: "POST",
      headers: {
        "content-type": "application/json",
        accept: "application/json, text/event-stream",
        "x-jiti-bridge-token": token
      },
      body: JSON.stringify({ jsonrpc: "2.0", id, method, params })
    });
    if (response.status !== 200) {
      throw new Error(`Unexpected MCP HTTP status ${response.status}: ${await response.text()}`);
    }
    const payload = await response.text();
    if (response.headers.get("content-type")?.includes("text/event-stream")) {
      const dataLine = payload.split(/\r?\n/).find((line) => line.startsWith("data:"));
      if (!dataLine) throw new Error(`MCP SSE response did not contain a data event: ${payload}`);
      return JSON.parse(dataLine.slice(5).trim());
    }
    return JSON.parse(payload);
  };

  try {
    await waitForServer();

    const liveness = await fetch(`${base}/healthz`);
    assert.equal(liveness.status, 200);
    assert.deepEqual(await liveness.json(), {
      service: "jiti-mcp-gateway",
      status: "alive"
    });

    const readiness = await fetch(`${base}/readyz`);
    assert.equal(readiness.status, 200);
    assert.deepEqual(await readiness.json(), {
      service: "jiti-mcp-gateway",
      status: "ready",
      scope: "local_gateway_only"
    });

    const malformed = await fetch(`${base}/mcp`, {
      method: "POST",
      headers: {
        "content-type": "application/json",
        "x-jiti-bridge-token": token
      },
      body: "{invalid-json"
    });
    assert.equal(malformed.status, 400);
    assert.deepEqual(await malformed.json(), { error: "invalid_request" });

    const tooLarge = await fetch(`${base}/mcp`, {
      method: "POST",
      headers: {
        "content-type": "application/json",
        "x-jiti-bridge-token": token
      },
      body: JSON.stringify({ data: "x".repeat(70_000) })
    });
    assert.equal(tooLarge.status, 413);
    assert.deepEqual(await tooLarge.json(), { error: "request_too_large" });

    const denied = await fetch(`${base}/mcp`, {
      method: "POST",
      headers: { "content-type": "application/json" },
      body: JSON.stringify({ jsonrpc: "2.0", id: 1, method: "initialize", params: {} })
    });
    assert.equal(denied.status, 401);

    const oversizedShape = Object.fromEntries(
      Array.from({ length: 129 }, (_, index) => [`field_${index}`, index])
    );
    const rejected = await fetch(`${base}/mcp`, {
      method: "POST",
      headers: {
        "content-type": "application/json",
        "x-jiti-bridge-token": token
      },
      body: JSON.stringify({
        jsonrpc: "2.0",
        id: 2,
        method: "initialize",
        params: oversizedShape
      })
    });
    assert.equal(rejected.status, 413);

    const oversizedBatch = Array.from({ length: 17 }, (_, index) => ({
      jsonrpc: "2.0",
      id: index + 10,
      method: "ping",
      params: {}
    }));
    const batchRejected = await fetch(`${base}/mcp`, {
      method: "POST",
      headers: {
        "content-type": "application/json",
        "x-jiti-bridge-token": token
      },
      body: JSON.stringify(oversizedBatch)
    });
    assert.equal(batchRejected.status, 413);

    const initialized = await rpc(3, "initialize", {
      protocolVersion: "2025-03-26",
      capabilities: {},
      clientInfo: { name: "jiti-ci-test", version: "0.0.1" }
    });
    assert.ok(initialized.result);

    const listed = await rpc(4, "tools/list");
    assert.deepEqual(listed.result?.tools?.map((tool) => tool.name), ["jiti_status"]);

    const called = await rpc(5, "tools/call", {
      name: "jiti_status",
      arguments: {}
    });
    assert.match(called.result?.content?.[0]?.text ?? "", /"capabilityLevel":"status-only"/);
  } finally {
    child.kill("SIGTERM");
    await new Promise((resolve) => {
      if (child.exitCode !== null) return resolve();
      child.once("exit", () => resolve());
      setTimeout(() => {
        child.kill("SIGKILL");
        resolve();
      }, 2_000);
    });
  }
});


test("gateway refuses non-loopback bind addresses", async () => {
  const child = spawn(process.execPath, ["dist/server.js"], {
    env: {
      ...process.env,
      JITI_MCP_HOST: "0.0.0.0",
      JITI_MCP_PORT: "18001",
      JITI_MCP_TOKEN: "test-token-that-is-at-least-32-characters-long"
    },
    stdio: ["ignore", "ignore", "pipe"]
  });
  const exitCode = await new Promise((resolve) => {
    const timer = setTimeout(() => {
      child.kill("SIGKILL");
      resolve(null);
    }, 3_000);
    child.once("exit", (code) => {
      clearTimeout(timer);
      resolve(code);
    });
  });
  assert.equal(exitCode, 1);
});
