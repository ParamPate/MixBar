# Volume

A free volume mixer for macOS that lives in the menu bar. Every app playing sound gets its own slider, like the Volume Mixer on Windows.

## Why I built this

It started with FaceTime. I'd be working with music on and a FaceTime call going, and FaceTime was always way louder than everything else. Turning my Mac down didn't help, because that turned the music down with it.

Lectures were the same story. I'd sit down to watch one and something else would be louder than the professor. macOS gives you one volume slider for the whole computer, so the only real fix was opening each app, hunting for its own volume setting, and hoping it had one. Most of the time I just gave up and lived with it.

So I went looking for an app to fix it. The App Store had a few volume mixers, and they worked, right up until I settled into a lecture and a popup ad slid over the screen. Every one I tried did the same thing, and always right when I'd finally started to focus.

That's when I decided to build my own. Volume sits in the menu bar and puts every app that's making sound in one place, each with its own slider. You can turn FaceTime down without touching your music, and nothing pops up while you're trying to pay attention.

## Build

Needs macOS 14.2 or later, because it uses Core Audio process taps.

```bash
./build.sh
open build/Volume.app
```

The first time you change an app's volume, macOS asks for permission to capture system audio.

## License

MIT. See [LICENSE](LICENSE).
