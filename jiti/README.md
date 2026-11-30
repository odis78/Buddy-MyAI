# Jiti

Jiti is a separately developed Android companion designed to expose explicitly approved phone and terminal capabilities to ChatGPT through an authenticated MCP gateway.

## Isolation contract

- All Jiti work lives under `/jiti` on `feature/jiti-chatgpt-core`.
- Existing Buddy source, Gradle files, manifests, package IDs, tunnel configs, release keys, and workflows are not modified by Jiti commits.
- The branch starts from the known Buddy 2.3.19-JITI checkpoint. This is a source baseline, not a decision to ship or reuse Buddy as the Jiti application.
- Jiti's Android application ID is `com.jiti.assistant`; it must never share Buddy's application ID or signing identity.
- Jiti services use a separate configuration namespace and isolated port allocation.

## Modules

- `android/`: independent Android application.
- `mcp-server/`: authenticated MCP gateway.
- `tunnel/`: tunnel lifecycle and port-allocation design.
- `docs/`: architecture, security, port and release contracts.

## Current status

Architecture and isolated scaffolding only. No phone-control tools, remote tunnel, unattended command execution, APK release, or production-ready ChatGPT connection is claimed yet.

## Build

See [Android build](android/README.md) and [MCP gateway](mcp-server/README.md).
