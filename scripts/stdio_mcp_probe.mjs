#!/usr/bin/env node
import { spawn } from "node:child_process";

const [script, expectedName, expectedVersion, expectedCountText] = process.argv.slice(2);
const expectedCount = Number(expectedCountText);
if (!script || !expectedName || !expectedVersion || !Number.isInteger(expectedCount) || expectedCount < 1) {
  throw new Error("Usage: node stdio_mcp_probe.mjs <server.mjs> <name> <version> <tool-count>");
}

const child = spawn(process.execPath, [script], { stdio: ["pipe", "pipe", "pipe"] });
let stdout = "";
let stderr = "";
let buffer = "";
const replies = new Map();
let settled = false;

const fail = (message) => {
  if (settled) return;
  settled = true;
  clearTimeout(timer);
  child.kill("SIGKILL");
  process.stderr.write(message + "\n" + stderr.slice(-4000) + "\n" + stdout.slice(-4000) + "\n");
  process.exitCode = 1;
};

const timer = setTimeout(() => fail("MCP stdio probe timed out"), 10000);

child.stdout.setEncoding("utf8");
child.stderr.setEncoding("utf8");
child.stdout.on("data", chunk => {
  stdout += chunk;
  buffer += chunk;
  let newline;
  while ((newline = buffer.indexOf("\n")) >= 0) {
    const line = buffer.slice(0, newline).trim();
    buffer = buffer.slice(newline + 1);
    if (!line) continue;
    try {
      const message = JSON.parse(line);
      if (message.id !== undefined) replies.set(String(message.id), message);
    } catch {
      fail("MCP server emitted non-JSON stdout");
      return;
    }
  }
});
child.stderr.on("data", chunk => { stderr += chunk; });

child.on("error", error => fail("Could not start MCP server: " + error.message));
child.on("close", code => {
  if (settled) return;
  clearTimeout(timer);
  if (code !== 0) {
    settled = true;
    process.stderr.write("MCP server exited with code " + code + "\\n" + stderr.slice(-4000) + "\\n");
    process.exitCode = 1;
    return;
  }
  settled = true;
  const initialized = replies.get("1");
  const listed = replies.get("2");
  const server = initialized?.result?.serverInfo;
  const tools = listed?.result?.tools;
  if (server?.name !== expectedName || server?.version !== expectedVersion) {
    process.stderr.write("Unexpected MCP identity: " + JSON.stringify(server) + "\n");
    process.exitCode = 1;
    return;
  }
  if (!Array.isArray(tools) || tools.length !== expectedCount) {
    process.stderr.write("Unexpected MCP tool inventory: expected " + expectedCount + ", got "
      + (Array.isArray(tools) ? tools.length : "no tools/list") + "\n");
    process.exitCode = 1;
    return;
  }
  if (expectedName === "droidmcp-filesystem") {
    const forbidden = /^(write|delete|move|copy|create|remove|rename)_/i;
    const unsafe = tools.map(tool => tool.name).filter(name => forbidden.test(name));
    if (unsafe.length) {
      process.stderr.write("Read-only DroidMCP exposed mutating tools: " + unsafe.join(", ") + "\n");
      process.exitCode = 1;
      return;
    }
  }
  process.stdout.write("MCP_STDIO_READY=" + expectedName + ";" + expectedVersion + ";" + tools.length + "\n");
});

child.stdin.write(JSON.stringify({
  jsonrpc: "2.0", id: 1, method: "initialize",
  params: {
    protocolVersion: "2025-06-18",
    capabilities: {},
    clientInfo: { name: "buddy-ci-probe", version: "1.0.0" }
  }
}) + "\n");
child.stdin.write(JSON.stringify({ jsonrpc: "2.0", method: "notifications/initialized" }) + "\n");
child.stdin.write(JSON.stringify({ jsonrpc: "2.0", id: 2, method: "tools/list" }) + "\n");
child.stdin.end();
