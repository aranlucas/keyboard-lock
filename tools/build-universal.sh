#!/usr/bin/env bash
set -euo pipefail

xcodebuild -project KeyboardLock.xcodeproj -scheme KeyboardLock \
  -configuration Release -destination 'generic/platform=macOS' \
  -derivedDataPath build "$@" build

app='build/Build/Products/Release/Keyboard Lock.app'
architectures=$(lipo -archs "$app/Contents/MacOS/Keyboard Lock")
if [[ " $architectures " != *' arm64 '* || " $architectures " != *' x86_64 '* ]]; then
  echo "::error::Expected arm64 and x86_64 in the app binary, found: $architectures"
  exit 1
fi
codesign --verify --deep --strict "$app"
