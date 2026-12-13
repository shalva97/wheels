# ScrollKT

A tiny macOS menu-bar app that makes a mouse scroll wheel behave like on Windows and Linux: every notch scrolls a fixed number of lines (4), with no acceleration. Trackpad and Magic Mouse scrolling are left untouched.

Requires macOS 13 or later on Apple Silicon.

## Install

```bash
curl -fsSL -o /tmp/ScrollKT.pkg https://github.com/shalva97/wheels/releases/latest/download/ScrollKT.pkg && sudo installer -pkg /tmp/ScrollKT.pkg -target / && open /Applications/ScrollKT.app
```

The app isn't signed with an Apple Developer ID. Downloading it with `curl` avoids the "Apple could not verify…" warning you'd get from a browser download.

On first launch, grant **Accessibility** permission in System Settings → Privacy & Security → Accessibility. The app picks it up within a couple of seconds; no restart needed. Use **Start at Login** in the menu-bar item to launch it automatically.

## Build

```bash
./build.sh
```

This produces `build/ScrollKT.app` and `build/ScrollKT.pkg`.
