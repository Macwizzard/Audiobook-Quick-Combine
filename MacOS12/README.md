# m4b-tool flow (macOS 12)

An alternative to the main script in this repo. It is a thin Finder Quick Action wrapper around [m4b-tool](https://github.com/sandreas/m4b-tool) by sandreas (MIT license), which merges a folder of audio files into one chaptered `.m4b`.

> **Status:** worked for the author on macOS 12. Untested elsewhere. Hobby project: no support or maintenance is promised.

## When to use this one

- **This flow:** you have Homebrew working and want m4b-tool to do the merging. The script is only a few lines.
- **The main script** (`make-audiobook.sh` in the top folder): no Homebrew or PHP needed. It uses Apple's `afconvert` plus ffmpeg, and adds logging, popups, and progress.

## Requirements

- macOS with [Homebrew](https://brew.sh) installed.
- Homebrew's own support for older macOS versions is limited. Its 5.0 release notes say it will not run on macOS Mojave (10.14) and older. On unsupported or older versions, installs may compile from source and take a long time, or fail.

## Install

```zsh
brew tap sandreas/tap
brew install php ffmpeg fdk-aac-encoder mp4v2
brew install --ignore-dependencies sandreas/tap/m4b-tool
m4b-tool --version
```

- `php` is listed explicitly because installing m4b-tool with `--ignore-dependencies` skips it, and m4b-tool needs PHP to run.
- Check the [m4b-tool README](https://github.com/sandreas/m4b-tool) for current install instructions. These steps are what worked for the author, not a fresh copy of the project's docs.

## Where Homebrew puts things (and why the script's PATH line matters)

Homebrew installs command-line tools into a `bin` folder inside its install location (its "prefix"). The prefix depends on your Mac:

| Mac | Homebrew prefix | Tools live in |
|---|---|---|
| Apple silicon | `/opt/homebrew` | `/opt/homebrew/bin` |
| Intel | `/usr/local` | `/usr/local/bin` |

The script's `export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"` line lists both, so it covers either kind of Mac. Automator does not load your Terminal's PATH, so without that line `m4b-tool`, `php`, and `ffmpeg` can't be found, and you'd see errors like `command not found: ffmpeg` or `env: php: No such file or directory`.

**Check that yours match.** In Terminal:

```zsh
brew --prefix                # prints your Homebrew prefix
which m4b-tool php ffmpeg    # prints where each tool actually lives
```

Every folder shown by `which` should appear in the script's `PATH` line. If one doesn't (a custom Homebrew location, for example), add that folder to the front of the line:

```zsh
export PATH="/your/custom/bin:/opt/homebrew/bin:/usr/local/bin:$PATH"
```

**Common install problems**

- **`php: No such file or directory`:** PHP isn't installed. The `--ignore-dependencies` install above skips it, so run `brew install php`.
- **A very long compile** (for example `cmake` or LLVM in the output): Homebrew has no prebuilt package for your macOS version and is building from source. This can take a long time. Leave the Mac awake and plugged in.
- **Git errors from Homebrew itself** (such as a minimum Git version): your macOS version is probably older than Homebrew supports. See the Requirements section.

## Test it by hand first

```zsh
m4b-tool merge "/path/to/Book Folder" --output-file="$HOME/Desktop/test.m4b" --use-filenames-as-chapters
```

## Make the Quick Action

1. In Automator, choose **File > New > Quick Action**. (Not "Workflow" or "Application". Only a Quick Action shows up in Finder's right-click menu.)
2. Set "Workflow receives current" to **folders** in **Finder**.
3. Add a **Run Shell Script** action. Set Shell to `/bin/zsh` and Pass input to **as arguments**.
4. Paste in the contents of `make-audiobook-m4btool.sh` and save it.
5. In Finder, right-click a book folder and choose **Quick Actions**, then your action's name.

The output `Book Folder.m4b` is written next to the folder you right-clicked.

## Notes

- Automator does not load your Terminal's PATH, so the script sets it. If it still reports `command not found`, run `which m4b-tool php ffmpeg` in Terminal and make sure each folder shown is in the script's `PATH` line.
- Files merge in sorted filename order. Chapter names come from the filenames.
- There is no logging, progress display, or error popup in this version. Run it from Terminal to see m4b-tool's own output.

## Credits and license

- [m4b-tool](https://github.com/sandreas/m4b-tool) by sandreas, MIT license. This script only calls it.
- [FFmpeg](https://ffmpeg.org), used by m4b-tool.
- Written with help from Claude (Anthropic).
- This script: GPL-3.0-or-later. See the `LICENSE` file in the top folder.
