# Upstream and Buddy capability audit

Audit date: 2026-11-30

## Repositories

- Upstream Buddy project: https://github.com/ghorbelhamdi/buddy-android
- User-owned fork: https://github.com/odis78/Buddy-MyAI
- Read-only source baseline for this Jiti branch: `work/buddy-myai-2.3.19-JITI-token-rotation`
- Baseline commit: `f774238260354787e9666a0279fed8f7c0fe935c`
- Upstream project advertises Apache-2.0; preserve applicable copyright and license notices for any source adapted from it.

## Observed existing Buddy components

| Component | Observed behavior | Jiti decision |
|---|---|---|
| `McpServer.java` | Streamable HTTP MCP server, loopback binding, bearer-token checks, fixed port 8766 | Reimplement gateway independently; retain per-request auth and loopback default; do not copy fixed port |
| `Tools.java` | Large Android tool registry, Accessibility-based UI operations, screenshots, app actions, terminal/background operations and subagent entry points | Use as a capability reference; audit each operation and implement least-privilege Jiti adapters |
| `PhoneTools.java` | Android platform functions including clipboard, alarms, notifications, media and calendar | Reimplement individually with runtime permissions and explicit approvals |
| `SshServer.java` | OpenSSH inside Buddy Linux, loopback port 8767, one-time public-key enrollment | Do not expose or reuse; SSH is not Jiti's MCP transport |
| `Tailnet.java` | Optional per-device tokens for MCP access over Tailscale VPN | Candidate architecture reference only; Jiti needs its own identity and revocation model |
| `McpServers.java` | Proxy for user-configured MCP servers | Candidate reference; not part of initial Jiti gateway |
| `Relay.java` | Local API-key relay through the MCP server port | Not needed for the initial ChatGPT connector; any future API relay must isolate secrets |
| `Linux.java` / `TermSession.java` | PRoot/Linux process and terminal support | Reimplement or adapt only after reviewing process boundaries and cancellation |
| `Helpers.java` / subagent paths in `Tools.java` | Delegation and parallel helper workflows | Design a Jiti coordinator with explicit task/tool/resource scopes |
| `Updates.java` | Buddy release-based updater | Do not reuse its release endpoint or signing identity; Jiti requires its own package and signing lineage |

## Port observations

- MCP server constant: TCP 8766, loopback only.
- OpenSSH server constant: TCP 8767, loopback only.
- Relay and MCP proxy comments mention TCP 8765, but the inspected relay URL is constructed using `McpServer.PORT` (8766). Treat 8765 as a documentation discrepancy until the actual server binding is traced.
- Tailscale access is a separate optional VPN path, not the same as the local listener.
- The Jiti logical ranges in `PORTS.md` are deliberately separate. They are reservations for Jiti's own services, not an instruction to reconfigure Buddy.

## Reuse policy

No existing Buddy source files have been modified by the Jiti commits. The Jiti application is a separate Gradle project under `jiti/android`, with package ID `com.jiti.assistant`. Components are not copied wholesale. Each proposed adaptation requires a source review, license review, permission analysis, and isolated test.

## Open audit items

- Trace the actual listener for the legacy 8765 proxy paths.
- Inspect Buddy's process supervision and tunnel startup/recovery before designing Jiti's supervisor.
- Inspect the precise authorization checks and approval flow around every write-capable phone tool.
- Determine which Android APIs require Accessibility, Shizuku, Wireless debugging, notification access or package-installer consent on API 34+.
- Confirm the exact Termux integration contract on the target device.
