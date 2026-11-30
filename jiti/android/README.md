# Jiti Android application

This is an independent Gradle project. It does not depend on the Buddy `:app` module.

## Identity

- Namespace: `com.jiti.assistant`
- Application ID: `com.jiti.assistant`
- Minimum Android: API 30
- Package/signing identity must remain stable for in-place upgrades.

## Build

From this directory, with Android SDK and JDK installed:

```bash
./gradlew :app:assembleDebug
```

The first milestone is a clean, independently buildable application shell. Device control, MCP transport and update installation are implemented only after the permission and security contracts are tested.
