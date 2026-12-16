# Volume

A free per-app volume mixer for macOS, like the Volume Mixer on Windows.
It lives in the menu bar and gives every app that is playing sound its own slider.

Requires macOS 14.2 or later (it uses Core Audio process taps).

## Build

```bash
./build.sh
open build/Volume.app
```

The first time you change an app's volume, macOS asks for permission to capture system audio.
