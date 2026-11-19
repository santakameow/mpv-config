# Personal mpv configuration

A portable, keyboard-friendly [mpv](https://mpv.io/) setup with a modern interface, recursive subtitle and audio discovery, Anime4K shaders, animated WebP creation, thumbnail previews, mouse gestures, and Russian keyboard-layout support.

## Features

- [uosc](https://github.com/tomasklaen/uosc) interface with a compact timeline, searchable menus, track selectors, playlist controls, subtitle downloading, and an on-screen key-binding reference.
- [thumbfast](https://github.com/po5/thumbfast) thumbnail previews on the timeline.
- Recursive subtitle and external-audio discovery through `fuzzydir.lua`. With `sub-file-paths=**` and `audio-file-paths=**`, mpv searches subfolders up to the script's configured depth and fuzzily matches files to the current video.
- Anime4K shader presets, with six quality modes that can be changed while a video is playing.
- Animated WebP clip creation, optionally with embedded SRT subtitles. FFmpeg is required.
- WebP screenshots saved to `~/Pictures/screenshots/mpv`.
- Mouse and touchscreen gestures for seeking, volume, and playback speed.
- Matching shortcuts for the Russian ЙЦУКЕН keyboard layout.
- Automatic resume position with mpv's watch-later files.
- Automatic ICC display-profile selection and tone-mapping settings.

## Key bindings

These are the bindings added or changed by this configuration. mpv's other default bindings continue to work unless overridden here.

### Playback and navigation

| Key | Action |
| --- | --- |
| `Left click` | Pause or resume and show the uosc pause indicator |
| `Right click` | Open the blurred uosc menu |
| `Space` / `k` | Pause or resume |
| `m` | Mute or unmute |
| `Left` / `Right` | Seek backward or forward 5 seconds |
| `j` / `l` | Seek backward or forward 10 seconds |
| `Ctrl+Left` / `Ctrl+Right` | Go to the previous or next chapter |
| `,` / `.` | Step one frame backward or forward |
| `0`–`9` | Jump to 0%–90% of the file |
| `N` / `P` | Play the next or previous item |
| `q` | Quit and save the current playback position |

### Audio, subtitles, speed, and display

| Key | Action |
| --- | --- |
| `Wheel up` / `Wheel down` | Raise or lower volume by 5 |
| `Up` / `Down` | Raise or lower volume by 5 |
| `c` | Show or hide subtitles |
| `<` / `>` | Decrease or increase playback speed by 0.25 |
| `\` | Reset playback speed to 1× |
| `f` | Toggle fullscreen |

### uosc

| Key | Action |
| --- | --- |
| `Tab` | Show or hide the uosc interface |
| `Menu` | Open the uosc menu |
| `Ctrl+/` | Show the searchable key-binding menu |

### Anime4K

| Key | Action |
| --- | --- |
| `Ctrl+1` | Mode A — high-quality restore and upscale |
| `Ctrl+2` | Mode B — soft high-quality restore and upscale |
| `Ctrl+3` | Mode C — denoise and upscale |
| `Ctrl+4` | Mode A+A — stronger restore and upscale |
| `Ctrl+5` | Mode B+B — stronger soft restore and upscale |
| `Ctrl+6` | Mode C+A — denoise, restore, and upscale |
| `Ctrl+0` | Disable all Anime4K shaders |

Mode A is enabled by default in `mpv.conf`. Shader paths use individual `glsl-shaders-append` entries so the same configuration works on Linux, macOS, and Windows.

### Animated WebP clips

| Key | Action |
| --- | --- |
| `w` | Set the clip start time |
| `Shift+w` | Set the clip end time |
| `Ctrl+w` | Create an animated WebP |
| `Ctrl+Shift+w` | Create an animated WebP with the selected SRT subtitle track burned in |

Clips are saved to `~/Pictures/screenshots/mpv`. A small circle in the upper-right corner is displayed while FFmpeg is working.

### Mouse gestures

| Gesture | Action |
| --- | --- |
| Drag left/right with the left mouse button | Seek through the video with inertia |
| Drag up/down with the left mouse button | Adjust volume |
| Drag left/right with the middle mouse button | Adjust playback speed |

Gestures are disabled by default so they do not override the left-click pause binding or uosc controls. Enable them with `autostart=1` in `script-opts/gestures.conf`, or bind a key to `script-binding gestures/toggle`. Set `speed_enabled=0` to disable speed gestures.

## Requirements

- mpv 0.42 or newer is recommended. This configuration is tested with mpv 0.42.0.
- [FFmpeg](https://ffmpeg.org/) to create animated WebP clips. It can be available as `ffmpeg` in your system `PATH`, placed beside `mpv.exe` in a portable installation, or configured explicitly.
- A graphics setup supported by mpv's `gpu-next` video output for Anime4K shaders.

The uosc, thumbfast, fuzzydir, gesture, keyboard-layout, and Anime4K files used by this setup are already included in the repository.

## Installation

### Optional complete portable Windows setup

You can get all player and FFmpeg binaries from the [mpv-winbuild-cmake releases](https://github.com/shinchiro/mpv-winbuild-cmake/releases):

1. Download the latest regular `mpv-<architecture>-...7z` archive. Do not choose `mpv-dev`; that package is intended for software development.
2. Download the matching `ffmpeg-<architecture>-...7z` archive from the same release. For example, pair the `x86_64` mpv and FFmpeg archives.
3. Extract every file from both archives into the same folder. The result should contain `mpv.exe` and `ffmpeg.exe` together.
4. Put this repository's files in a `portable_config` folder beside `mpv.exe`.

This produces a self-contained installation. The animated-WebP script automatically finds the adjacent `ffmpeg.exe`, so no system `PATH` change is necessary.

### General installation

1. Install mpv and install FFmpeg if you want animated WebP creation. Portable Windows builds can place `ffmpeg.exe` beside `mpv.exe`; no system `PATH` change is required.
2. Download or clone this repository.
3. Copy the repository contents into your mpv configuration directory:
   - Portable Windows mpv: the `portable_config` folder beside `mpv.exe`
   - Standard Windows installation: `%APPDATA%\mpv`
   - Linux: `~/.config/mpv`
   - macOS: `~/.config/mpv`
4. Create `~/Pictures/screenshots/mpv` if it does not already exist. The WebP script creates it automatically, but mpv may require it to exist before taking a normal screenshot.
5. Start mpv. Press `Ctrl+/` to view the active bindings from inside the player.

If you already have an mpv configuration, back it up and merge these files instead of overwriting your existing settings.

## Customization

- `mpv.conf` — general playback settings, screenshot location and format, recursive subtitle/audio paths, default Anime4K chain, cache, color management, and tone mapping.
- `input.conf` — keyboard and mouse bindings. Edit this file to change shortcuts or remove Anime4K presets.
- `script-opts/uosc.conf` — uosc layout, controls, sizes, colors, opacity, animation, language, and menu behavior.
- `script-opts/thumbfast.conf` — thumbnail size, rendering, networking, and hardware-decoding options.
- `script-opts/webp.conf` — optional animated-WebP overrides. Supported settings include `ffmpeg_path`, `dir`, `rez`, `fps`, `lossless`, `quality`, `compression_level`, and `loop`. The script automatically checks beside `mpv.exe` in portable installations before falling back to the system `PATH`.
- `script-opts/fuzzydir.conf` — optional recursive-search settings: `enabled`, `max_search_depth`, `discovery_threshold`, and `use_powershell`.
- `script-opts/gestures.conf` — optional gesture settings such as `autostart`, `deadzone`, `pixels_per_second`, `volume_modifier`, and `speed_enabled`.
- `scripts/russian-layout-bindings.lua` — keyboard-layout mapping. Remove the file if Russian-layout mirroring is not needed, or adapt its map for another layout.
- `shaders/` — Anime4K shader files. The active shader chains are defined in `mpv.conf` and `input.conf`.

For example, create `script-opts/webp.conf` to choose a different output folder or FFmpeg executable:

```ini
dir=~/Pictures/screenshots/mpv
ffmpeg_path=ffmpeg
rez=600
fps=15
quality=90
```

Paths beginning with `~/` are resolved relative to each user's home directory, so the active configuration does not contain a personal username or an absolute drive path.
