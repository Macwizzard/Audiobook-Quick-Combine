#!/bin/bash
# make-audiobook.sh  v0.1.0
# Merges a folder of audio files into one chaptered .m4b audiobook.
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
#   ffmpeg / ffprobe : The FFmpeg project, https://ffmpeg.org
#                      Static macOS builds by Helmut K. C. Tessarek, https://evermeet.cx/ffmpeg/
#   afconvert        : Apple Inc., included with macOS
#   Written with help from Claude (Anthropic)
#
# Requires: macOS (written for 10.14), ffmpeg and ffprobe installed (use which ffmpeg if you have  
# path errors)
# Status  : hobby project, tested with a few filetypes, no support promised (but I'll probably try)
#
# Usage
#   Terminal      : ./make-audiobook.sh "/path/to/Book Folder"
#   Debug trace   : DEBUG=1 ./make-audiobook.sh "/path/to/Book Folder"
#   Quick Action  : paste into a Run Shell Script action (shell /bin/bash,
#                   pass input "as arguments") in an Automator Quick Action
#                   that receives folders in Finder.
# Output: "Book Folder.m4b" is written next to the book folder.
# Log   : ~/Library/Logs/make-audiobook.log

# ---------- Settings ----------
VERSION="0.1.0"
FF="${FF:-/usr/local/bin/ffmpeg}"     # path to ffmpeg (override with FF=/other/path)
FP="${FP:-/usr/local/bin/ffprobe}"    # path to ffprobe (override with FP=/other/path)
BITRATE="192000"   # AAC bitrate in bits per second (192000 = 192 kbps)
RATE="44100"       # sample rate every file is converted to
CHANNELS="2"       # 2 = stereo, 1 = mono

# Audio file types the script accepts (lowercase, separated by spaces)
EXTS="mp3 mp2 aac m4a m4b wav aif aiff aifc flac ogg oga opus wma wv ape caf"

# Common non-audio files that are silently ignored
IGNORE="jpg jpeg png gif bmp txt nfo pdf m3u m3u8 cue log sfv md5 xml json html htm url ini db plist rtf"

DEBUG="${DEBUG:-0}"                              # 1 = very verbose trace
LOG="$HOME/Library/Logs/make-audiobook.log"      # log file location

# ---------- Logging ----------
# Terminal run: show output on screen AND save it. Quick Action run: save it only.
HAVE_TTY=0; [ -t 1 ] && HAVE_TTY=1
mkdir -p "$(dirname "$LOG")"
if [ "$HAVE_TTY" = 1 ]; then exec > >(tee -a "$LOG") 2>&1; else exec >> "$LOG" 2>&1; fi

log() { printf '%s  %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$*"; }
log "===== Run started (v$VERSION). Folders received: $# ====="

FFLOG="error"                                    # ffmpeg prints errors only...
if [ "$DEBUG" = "1" ]; then FFLOG="info"; set -x; fi   # ...unless debugging

# ---------- Popups, notifications, progress ----------
# Error popup. $1 = headline, $2 = message.
alert() {
  osascript -e 'on run argv' \
            -e 'display alert (item 1 of argv) message (item 2 of argv) as critical' \
            -e 'end run' "$1" "$2" > /dev/null 2>&1
}

# Notification banner. $1 = text, $2 = title.
notify() {
  osascript -e 'on run argv' \
            -e 'display notification (item 1 of argv) with title (item 2 of argv)' \
            -e 'end run' "$1" "$2" > /dev/null 2>&1
}

# Terminal progress bar with ETA. $1 = files done, $2 = total, $3 = start time (epoch seconds)
progress() {
  [ "$HAVE_TTY" = 1 ] || return
  local done=$1 total=$2 t0=$3 elapsed eta pct filled bar
  elapsed=$(( $(date +%s) - t0 ))
  pct=$(( done * 100 / total ))
  filled=$(( pct / 5 ))
  bar="$(printf '%*s' "$filled" '' | tr ' ' '#')$(printf '%*s' $((20 - filled)) '' | tr ' ' '-')"
  eta=0; [ "$done" -gt 0 ] && eta=$(( elapsed * (total - done) / done ))
  printf '\r[%s] %3d%%  %d/%d  elapsed %02d:%02d  ETA %02d:%02d   ' \
    "$bar" "$pct" "$done" "$total" $((elapsed/60)) $((elapsed%60)) $((eta/60)) $((eta%60)) > /dev/tty
}

# Check the tools exist before doing anything
if [ ! -x "$FF" ] || [ ! -x "$FP" ]; then
  log "ERROR: ffmpeg or ffprobe not found or not executable (looked for: $FF and $FP)"
  alert "ffmpeg not found" "Expected ffmpeg and ffprobe at:"$'\n'"$FF"$'\n'"$FP"$'\n\n'"See the log: $LOG"
  exit 1
fi

# ---------- Main ----------
for d in "$@"; do
  name="$(basename "$d")"
  log "--- Book: $name  ($d)"
  tmp="$(mktemp -d -t m4b)"          # scratch folder for parts and helper files
  all="$tmp/all.txt"                 # every visible file in the folder
  files="$tmp/files.txt"             # only the supported audio files
  list="$tmp/list.txt"               # converted parts to join
  meta="$tmp/meta.txt"               # book title and chapters
  : > "$files"; : > "$list"
  unsupported=""

  # List visible files directly inside the folder (hidden files skipped), sorted
  find "$d" -maxdepth 1 -type f ! -name '.*' | sort > "$all"

  # Sort each file into: supported audio, ignorable, or unsupported
  while IFS= read -r f; do
    ext="$(printf '%s' "${f##*.}" | tr 'A-Z' 'a-z')"
    case " $EXTS " in
      *" $ext "*) printf '%s\n' "$f" >> "$files" ;;
      *) case " $IGNORE " in
           *" $ext "*) log "ignored (non-audio): $(basename "$f")" ;;
           *) unsupported="$unsupported$(basename "$f")"$'\n' ;;
         esac ;;
    esac
  done < "$all"

  # POPUP: unsupported file types
  if [ -n "$unsupported" ]; then
    log "STOP: unsupported file types: $unsupported"
    alert "Unsupported file type" "Book: $name"$'\n\n'"These files are not a supported audio type:"$'\n'"$unsupported"$'\n'"Supported types: ${EXTS// /, }"
    rm -rf "$tmp"; continue
  fi

  # POPUP: no audio files found
  if [ ! -s "$files" ]; then
    log "STOP: no audio files found"
    alert "No audio files found" "Book: $name"$'\n\n'"Supported types: ${EXTS// /, }"
    rm -rf "$tmp"; continue
  fi

  total="$(wc -l < "$files" | tr -d ' ')"
  log "audio files found: $total"
  notify "Converting $total files for $name" "make-audiobook"

  printf ";FFMETADATA1\ntitle=%s\n" "$name" > "$meta"
  start=0       # current chapter start, in milliseconds
  n=0           # counter for numbering converted parts
  failed=0
  t0="$(date +%s)"

  while IFS= read -r f; do
    n=$((n+1))
    part="$tmp/part$(printf '%04d' "$n").m4a"
    log "[$n] converting: $(basename "$f")"
    progress $((n-1)) "$total" "$t0"

    # Step 1: Apple's encoder ("< /dev/null" keeps it from eating the file list)
    afconvert -f m4af -d "aac@$RATE" -c "$CHANNELS" -s 2 -b "$BITRATE" -q 127 \
      "$f" "$part" < /dev/null
    rc=$?

    # Step 2: fall back to ffmpeg's encoder if afconvert failed or made an empty file
    if [ "$rc" -ne 0 ] || [ ! -s "$part" ]; then
      log "[$n] afconvert failed (exit $rc), trying ffmpeg"
      rm -f "$part"
      "$FF" -nostdin -loglevel "$FFLOG" -i "$f" -vn -map_metadata -1 \
        -ar "$RATE" -ac "$CHANNELS" -c:a aac -b:a "$BITRATE" "$part"
      rc=$?
    else
      log "[$n] encoded with afconvert"
    fi

    # Step 3: if both failed, stop this book
    if [ "$rc" -ne 0 ] || [ ! -s "$part" ]; then
      log "[$n] ERROR: could not read/convert: $f (exit $rc)"
      alert "Can't read a file" "This file cannot be read. You must have borked it:"$'\n\n'"$(basename "$f")"$'\n\n'"Nothing was created for \"$name\". Log: $LOG"
      failed=1
      break
    fi

    # Length of the converted part, then chapter end = start + length (milliseconds)
    dur="$("$FP" -v error -show_entries format=duration -of csv=p=0 "$part" < /dev/null)"
    end="$(awk -v s="$start" -v d="$dur" 'BEGIN{printf "%d", s + d*1000}')"
    title="$(basename "${f%.*}")"
    log "[$n] chapter \"$title\"  ${start} ms -> ${end} ms"

    printf "[CHAPTER]\nTIMEBASE=1/1000\nSTART=%s\nEND=%s\ntitle=%s\n" "$start" "$end" "$title" >> "$meta"
    printf "file '%s'\n" "$part" >> "$list"
    start="$end"

    # Every 10 files, show a notification with a rough time-left estimate
    if [ $((n % 10)) -eq 0 ]; then
      el=$(( $(date +%s) - t0 ))
      eta=$(( el * (total - n) / n ))
      notify "$n of $total done, about $(( (eta + 59) / 60 )) min left" "$name"
    fi
  done < "$files"

  progress "$n" "$total" "$t0"
  if [ "$HAVE_TTY" = 1 ]; then printf '\n' > /dev/tty; fi

  if [ "$failed" -eq 1 ]; then rm -rf "$tmp"; continue; fi

  # Join the converted parts without re-encoding, add title and chapters,
  # and write the .m4b next to the book folder
  out="$(dirname "$d")/$name.m4b"
  log "joining $n parts into: $out"
  "$FF" -nostdin -loglevel "$FFLOG" -f concat -safe 0 -i "$list" -i "$meta" \
    -map 0:a -map_metadata 1 -map_chapters 1 \
    -c:a copy -f ipod "$out"
  rc=$?

  if [ "$rc" -ne 0 ]; then
    log "ERROR: final join failed (exit $rc)"
    alert "Couldn't build the audiobook" "The final join failed for \"$name\". Log: $LOG"
  else
    log "DONE: $out ($(du -h "$out" | cut -f1))"
    notify "Finished: $name" "make-audiobook"
  fi

  rm -rf "$tmp"
done

log "===== Run finished ====="
