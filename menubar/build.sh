#!/bin/sh
# Builds Nox.app, copies it to /Applications, and builds the two programs it runs.
# SWIFT_EXTRA_FLAGS adds swiftc flags, e.g. -disable-sandbox inside a sandbox.
set -eu
cd "$(dirname "$0")"
APP=build/Nox.app
mkdir -p build
export CLANG_MODULE_CACHE_PATH="$PWD/build/module-cache"
swift_() { swiftc -module-cache-path "$CLANG_MODULE_CACHE_PATH" -target arm64-apple-macos15.0 -swift-version 5 -O ${SWIFT_EXTRA_FLAGS:-} "$@"; }

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
swift_ Sources/*.swift -o "$APP/Contents/MacOS/Nox"
cp Info.plist "$APP/Contents/Info.plist"
codesign --force --sign - "$APP"

# Building these does not install the schedule.
support="$HOME/Library/Application Support/nox"
if [ -z "${SKIP_TOOLS:-}" ]; then
    mkdir -p "$support/bin"
    (cd .. && faber test . | tail -1 && faber build -o dist >/dev/null && cp dist/nox "$support/bin/nox")
    swift_ ../helper/nox-helper.swift -o "$support/bin/nox-helper"
fi
if [ -z "${SKIP_TOOLS:-}" ]; then
    rm -rf /Applications/Nox.app
    ditto "$APP" /Applications/Nox.app
    # Leave one copy, so Spotlight and login items find the right one.
    rm -rf "$APP"
    echo "Installed /Applications/Nox.app"
else
    echo "Built $PWD/$APP"
fi
