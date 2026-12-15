#!/bin/sh
# Copies the coach clips the watch uses (sounds/<coach>/<cue>.wav) into the watch app, as small AAC files.
set -e
cd "$(dirname "$0")/.."
OUT=ios/App/PulseWatch/Sounds
rm -rf "$OUT"
for v in camille mike rex jay bass kate dora nicola thorsten; do
  mkdir -p "$OUT/$v"
  for k in ready go lastround break blockrest cool three two one half done; do
    afconvert -f m4af -d aac -b 48000 "sounds/$v/$k.wav" "$OUT/$v/$k.m4a"
  done
done
du -sh "$OUT"
