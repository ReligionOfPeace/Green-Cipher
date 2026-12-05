#!/bin/zsh
set -euo pipefail
cd -- "$(dirname -- "$0")"
bundle='Green Cipher.saver'
mkdir -p "$bundle/Contents/MacOS"
cp Info.plist "$bundle/Contents/Info.plist"
xcrun clang -arch arm64 -arch x86_64 -mmacosx-version-min=14.0 -O2 -Wall -Wextra -Werror \
  -fobjc-arc -fmodules -framework AppKit -framework ScreenSaver -framework CoreText \
  -framework QuartzCore -bundle GreenCipher.m -o "$bundle/Contents/MacOS/GreenCipher"
codesign --force --sign - "$bundle"
codesign --verify --strict --verbose=2 "$bundle"
