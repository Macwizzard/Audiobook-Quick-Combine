#!/bin/zsh
# make-audiobook-m4btool.sh
# Merges a folder of audio files into one chaptered .m4b audiobook using m4b-tool.
#
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Copyright (C) 2026 Macwizzard (https://github.com/Macwizzard)
#
# This program is free software: you can redistribute it and/or modify
# it under the terms of the GNU General Public License as published by
# the Free Software Foundation, either version 3 of the License, or
# (at your option) any later version.
#
# This program is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
# GNU General Public License for more details.
#
# Credits
#   m4b-tool : sandreas, https://github.com/sandreas/m4b-tool (MIT license)
#              This script only calls m4b-tool. It does not include or modify it.
#   ffmpeg   : The FFmpeg project, https://ffmpeg.org (used by m4b-tool)
#   Written with help from Claude (Anthropic)
#
# Requires: macOS, Homebrew, and these packages (see README.md in this folder):
#           php, ffmpeg, fdk-aac-encoder, mp4v2, sandreas/tap/m4b-tool
# Status  : worked for the author on macOS 12; untested elsewhere.
#           Hobby project, no support promised.
#
# Usage (Automator Quick Action)
#   Workflow receives current: folders in Finder
#   Add a "Run Shell Script" action: Shell /bin/zsh, Pass input "as arguments",
#   then paste this script into it.
# Output: "Book Folder.m4b" is written next to the book folder.
#         Chapters are named after the source files.

# Automator's shell does not load your Terminal PATH, so Homebrew tools
# (m4b-tool, php, ffmpeg) are not found unless the PATH is set here.
# /opt/homebrew/bin is Apple silicon, /usr/local/bin is Intel.
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"

# Loop over each folder you right-clicked ("$@" is the list Automator passes in)
for d in "$@"; do
  # "< /dev/null" stops m4b-tool from reading the loop's input
  m4b-tool merge "$d" \
    --output-file="$(dirname "$d")/$(basename "$d").m4b" \
    --use-filenames-as-chapters < /dev/null
done
