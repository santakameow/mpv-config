# Personal mpv configuration

An [mpv](https://mpv.io/) setup with [uosc](https://github.com/tomasklaen/uosc) controls, timeline previews, Anime4K shaders, and animated WebP export. It also searches subfolders for matching subtitles and audio tracks.

## Install

1. Install mpv (0.42 or newer recommended). For animated WebP clips, install [FFmpeg](https://ffmpeg.org/) too.
2. Back up your existing configuration, then copy this repository’s contents into the folder below.
3. Restart mpv and press `Ctrl+/` to search all shortcuts.

| Platform | Configuration folder |
| --- | --- |
| Linux / macOS | `~/.config/mpv/` |
| Windows | `%APPDATA%\mpv\` |
| Windows portable | `portable_config\` beside `mpv.exe` |

For [portable Windows builds](https://github.com/shinchiro/mpv-winbuild-cmake/releases), place `ffmpeg.exe` beside `mpv.exe`. No `PATH` changes are needed.

## Shortcuts

| Key | Action |
| --- | --- |
| `Space` / left click | Pause or resume |
| `←` / `→` | Seek 5 seconds |
| `↑` / `↓` | Adjust volume |
| `c` | Toggle subtitles |
| Right click | Open the menu |
| `Ctrl+1`–`Ctrl+6` | Choose an Anime4K preset |
| `Ctrl+0` | Turn off Anime4K |

## Animated WebP clips

1. Press `w` at the start of the clip and `Shift+w` at the end.
2. Press `Ctrl+w` to export, or `Ctrl+Shift+w` to burn in the selected subtitles.

Embedded and external SRT, ASS, and SSA subtitles are supported. ASS and SSA retain their styling and positioning.

Clips are saved in `~/Pictures/screenshots/mpv/<video name>/`. Edit [script-opts/webp.conf](script-opts/webp.conf) to change the folder, shortcuts, width, frame rate, or quality. Set `auto_crop=yes` to remove black borders without stretching the image. This adds a second pass over the clip.

For playback settings, edit [mpv.conf](mpv.conf). For other shortcuts, edit [input.conf](input.conf).
