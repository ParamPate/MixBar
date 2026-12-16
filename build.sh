#!/bin/sh
# Builds build/MixBar.app without Xcode.
set -e
cd "$(dirname "$0")"
swift build -c release
APP=build/MixBar.app
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
cp .build/release/MixBar "$APP/Contents/MacOS/"
cp Resources/Info.plist "$APP/Contents/"
codesign --force --sign - "$APP"  # ad-hoc signature so macOS can remember the audio permission
echo "Built $APP"
