# Green Cipher

A native macOS screen saver inspired by Matrix-style digital rain. Katakana and digits fall in independently paced columns, with glowing tips and trails that fade into black. The saver has no third-party dependencies and makes no network requests.

![Green Cipher: falling green katakana and digits](docs/preview.png)

## Build and install

Requires Apple's Xcode Command Line Tools. From the repository:

```sh
./build.sh
```

This creates an ad-hoc signed `Green Cipher.saver` with Apple Silicon and Intel slices. It targets macOS 14 and later. Move the bundle to `~/Library/Screen Savers/` and reopen System Settings. On macOS 27, choose **Wallpaper → Screen Saver… → Custom → Other → Show All → Green Cipher**.

## Verify the animation

Run from a macOS desktop session after building:

```sh
xcrun clang -fobjc-arc -framework AppKit -framework ScreenSaver \
  -Wall -Wextra -Werror verify.m -o verify
./verify "$PWD/Green Cipher.saver"
```

The test loads the built bundle and checks that both preview and full-size views draw green glyphs, change over time, and stop changing when stopped. It saves one 1280×720 frame as `Green Cipher Preview.png`. The screenshot above came from the original build. The animation and gallery listing were verified on Apple Silicon with macOS 27.2.1; Intel execution and the idle lock-screen transition were not tested.
