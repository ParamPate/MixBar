# Volume

A free per-app volume mixer for macOS, like the Volume Mixer on Windows.
It lives in the menu bar and gives every app that is playing sound its own slider.

## Why I built this

My FaceTime calls were so loud they drowned out my other calls, and the same thing happened when I tried to watch a lecture. macOS has one volume slider for everything, so turning one app down meant turning them all down.

The mixer apps I found on the App Store all had popup ads that would interrupt me right when I started to focus. So I made my own: free, no ads, and it stays out of the way in the menu bar.

Requires macOS 14.2 or later (it uses Core Audio process taps).

## Build

```bash
./build.sh
open build/Volume.app
```

The first time you change an app's volume, macOS asks for permission to capture system audio.
