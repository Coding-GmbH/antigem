#!/usr/bin/env bash
# Use the tools in the shared x64 runner image. Do not change host-wide defaults.
set -euo pipefail

# Ubuntu packages and the hosted tool cache may coexist. Ignore stale paths and JVM warnings.
java_home=
for candidate in "${JAVA_HOME_21_X64:-}" "${JAVA_HOME:-}" /usr/lib/jvm/*21* \
        "${RUNNER_TOOL_CACHE:-/opt/hostedtoolcache}"/Java_*/21*/x64; do
    [[ -n $candidate && -x "$candidate/bin/javac" && -x "$candidate/bin/java" ]] || continue
    if version=$("$candidate/bin/javac" -version 2>&1) && grep -Eq '^javac 21([. +_-]|$)' <<<"$version"; then
        java_home=$candidate
        break
    fi
done
if [[ -z $java_home ]]; then
    echo "Missing JDK 21. Check JAVA_HOME_21_X64, JAVA_HOME or the runner's openjdk-21-jdk-headless package." >&2
    exit 1
fi
echo "Selected JDK 21 at $java_home"
sdk=${ANDROID_HOME:-${ANDROID_SDK_ROOT:-/usr/local/lib/android/sdk}}
export JAVA_HOME="$java_home" ANDROID_HOME="$sdk" ANDROID_SDK_ROOT="$sdk"
export PATH="$JAVA_HOME/bin:$sdk/cmdline-tools/latest/bin:$PATH"
command -v sdkmanager >/dev/null || { echo "Missing sdkmanager in the runner image" >&2; exit 1; }
command -v go >/dev/null || { echo "Missing Go in the runner image" >&2; exit 1; }
if [[ ${GITHUB_SERVER_URL:-} == https://github.com ]]; then
    command -v gh >/dev/null || { echo "Missing GitHub CLI in the runner image" >&2; exit 1; }
fi

# Go verifies and downloads the required toolchain for both native builds, never during check.
version=$(awk '$1 == "go" {print $2; exit}' agy_ide_bridge/go.mod)
[[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]
if [[ $VARIANT != check ]]; then
    GOTOOLCHAIN="go$version" go version
fi
{
    echo "JAVA_HOME=$JAVA_HOME"
    echo "ANDROID_HOME=$sdk"
    echo "ANDROID_SDK_ROOT=$sdk"
    echo "GOTOOLCHAIN=go$version"
} >> "$GITHUB_ENV"
printf '%s\n' "$JAVA_HOME/bin" "$sdk/cmdline-tools/latest/bin" >> "$GITHUB_PATH"
