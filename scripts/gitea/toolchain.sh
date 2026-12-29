#!/usr/bin/env bash
# Use the tools in the shared x64 runner image. Do not change host-wide defaults.
set -euo pipefail

java_home=${JAVA_HOME_21_X64:-${JAVA_HOME:-}}
# The runner stacks install Ubuntu OpenJDK alongside the image's default JDK.
if [[ -z ${JAVA_HOME_21_X64:-} && -x /usr/lib/jvm/java-21-openjdk-amd64/bin/javac ]]; then
    java_home=/usr/lib/jvm/java-21-openjdk-amd64
fi
sdk=${ANDROID_HOME:-${ANDROID_SDK_ROOT:-/usr/local/lib/android/sdk}}
if [[ ! -x "$java_home/bin/javac" || $("$java_home/bin/javac" -version) != "javac 21"* ]]; then
    echo "The runner image must provide JDK 21 via JAVA_HOME_21_X64 or JAVA_HOME." >&2
    exit 1
fi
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
