# Audiobook-Quick-Combine

A shell script (and Automator Quick Action) for macOS that merges a folder of audio files into a single chaptered `.m4b` audiobook. Each source file becomes one chapter, named after the file.

> **Status:** early draft, limited testing on macOS 10.14. Check the chapters in your player before relying on the output. This is a hobby project: no support or maintenance is promised.

## What it does

1. Takes one or more book folders.
2. Converts every audio file in a folder to AAC (Apple's `afconvert` first, ffmpeg's encoder as a fallback for formats `afconvert` can't read).
3. Joins the parts with ffmpeg, adds the book title and one chapter per file, and writes `Book Folder.m4b` next to the folder.

Supported input types: mp3, mp2, aac, m4a, m4b, wav, aif, aiff, aifc, flac, ogg, oga, opus, wma, wv, ape, caf. Files are joined in sorted filename order. A popup tells you if a folder holds an unsupported file type or a file that can't be read.

## Requirements

- macOS (written for 10.14)
- `ffmpeg` and `ffprobe`. They are **not** included in this repo. Install them any way you like. Static macOS builds are available from <https://evermeet.cx/ffmpeg/>.
- The script looks for them in `/usr/local/bin`. If yours live elsewhere, set the `FF` and `FP` lines near the top of the script, or run with `FF=/path/to/ffmpeg FP=/path/to/ffprobe`.

## Use it from Terminal

```bash
chmod +x make-audiobook.sh
./make-audiobook.sh "/path/to/Book Folder"
```

Tip: type `./make-audiobook.sh ` and drag the folder from Finder into the window. Use either quotes or backslashes for spaces in a typed path, not both.

A progress bar with an estimated time remaining shows in Terminal. For a full command trace, run with `DEBUG=1`.

## Use it as a Finder Quick Action

1. In Automator, choose **File > New > Quick Action**.
2. Set "Workflow receives current" to **folders** in **Finder**.
3. Add a **Run Shell Script** action. Set Shell to `/bin/bash` and Pass input to **as arguments**.
4. Paste the contents of `make-audiobook.sh` into the action and save it.
5. In Finder, right-click a book folder and choose **Quick Actions** and then your action's name.

Quick Action runs have no progress bar. You get notification banners at the start, every 10 files, and at the end, plus popups for errors.

## Settings

Edit these near the top of the script:

| Setting | Default | Meaning |
|---|---|---|
| `BITRATE` | `192000` | AAC bitrate in bits per second |
| `RATE` | `44100` | Sample rate every file is converted to |
| `CHANNELS` | `2` | 2 = stereo, 1 = mono |
| `EXTS` | see script | File types treated as audio |

## Logging

Everything is appended to `~/Library/Logs/make-audiobook.log`. Watch it live with:

```bash
tail -f ~/Library/Logs/make-audiobook.log
```

## Known caveats

- AAC encoding can leave tiny gaps at the joins.
- Subfolders are not scanned. Only files directly inside the folder are used.
- A book that mixes `afconvert`-encoded and ffmpeg-encoded parts hasn't been tested.
- Chapter markers depend on your player's support. Verify them in Music, Books, or your player of choice.

## AI disclosure

Written with help from Claude (Anthropic).

## Credits

- [FFmpeg](https://ffmpeg.org), the FFmpeg project. Static macOS builds by Helmut K. C. Tessarek at <https://evermeet.cx/ffmpeg/>.
- `afconvert`, Apple Inc., included with macOS.

## License

GPL-3.0-or-later. See the `LICENSE` file.
