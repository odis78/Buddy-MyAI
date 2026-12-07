#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
GRADLE="$ROOT/app/build.gradle.kts"
BUILD="$ROOT/.github/workflows/build.yml"
AUDIT="$ROOT/.github/workflows/autonomous-runtime-audit.yml"

grep -Fq 'applicationIdSuffix = ".test224fix"' "$GRADLE"
grep -Fq 'versionNameSuffix = "-test224fix"' "$GRADLE"
grep -Fq "package: name='app.buddy.myai.gt.test224fix'" "$BUILD"
grep -Fq "package: name='app.buddy.myai.gt.test224fix'" "$AUDIT"
grep -Fq "versionName='2.3.24-GT.2-test224fix'" "$AUDIT"
! grep -Fq "package: name='app.buddy.myai.gt.test224'" "$BUILD"
! grep -Fq "package: name='app.buddy.myai.gt.test224'" "$AUDIT"
grep -Fq 'MCP_PORT", "18768"' "$GRADLE"

echo "ok   candidate package is isolated from installed Test224"
echo "ok   candidate version label matches package identity"
echo "ok   existing Test224 package is not the candidate target"
echo "ok   original Test224 MCP port remains unchanged in source"
echo "4 checks, 0 failed"
