# Halfstep

A macOS menu bar app that transposes all Mac audio, or a single app's audio, in semitones and cents, in real time and without changing tempo. Built for musicians who want to play along in a different tuning from Spotify, Apple Music, YouTube or any other source.

Halfstep uses the Core Audio Process Tap API: no virtual audio driver or kernel extension.

## Status
Early development. Nothing to install yet.

## Requirements
- macOS 14.4 or later
- Xcode 27 to build

## Building
Dependencies are git submodules, so clone with:

```
git clone --recursive git@github.com:lehtaku/halfstep.git
```

In an existing clone, run `git submodule update --init`.

## Third-party code
- [Signalsmith Stretch](https://github.com/Signalsmith-Audio/signalsmith-stretch) (MIT): pitch shifting
- [Signalsmith Linear](https://github.com/Signalsmith-Audio/linear) (MIT): FFT and vector math for Stretch

## License
MIT. See [LICENSE](LICENSE).
