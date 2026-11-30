# Jiti port allocation policy

Port ranges below are logical reservations for planning, not fixed listeners. The implementation must bind the socket before reporting a port as acquired and must retain the bound socket or otherwise prevent a time-of-check/time-of-use race.

| Service | Reserved range | Default exposure |
|---|---:|---|
| MCP gateway | 18000-18099 | loopback only |
| Tunnel supervisor control | 18100-18199 | app-private / loopback |
| Device adapter | 18200-18299 | app-private / loopback |
| Termux adapter | 18300-18399 | app-private / loopback |
| Linux adapter | 18400-18499 | app-private / loopback |
| Agent workers | 18500-18599 | no inbound listener by default |

## Rules

1. Never assume a port is free based only on a previous scan.
2. Prefer one stable MCP gateway endpoint and internal IPC over many externally exposed listeners.
3. Persist service identity separately from the current port.
4. On restart, reconcile configured services with actual process/socket ownership.
5. A health check must verify the expected service identity, not merely an HTTP 200 response.
6. Never terminate an unknown process to free a port.
7. Do not reuse the existing Buddy/Termux tunnel ports or identifiers without a documented migration and explicit approval.
8. Port allocation failure must be visible and must not trigger a destructive cleanup.
