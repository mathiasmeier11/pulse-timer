#!/bin/sh
# Checks that the watch app's Swift port of build() gives exactly the same segments as index.html.
set -e
cd "$(dirname "$0")"
T=$(mktemp -d)
node dump-web.mjs > "$T/web.json"
swiftc -O -o "$T/port" ../../ios/App/PulseWatch/Core/Workout.swift main.swift 2>&1 | grep -v "^$" || true
"$T/port" "$T/web.json" > "$T/swift.json"
node compare.mjs "$T/web.json" "$T/swift.json"
rm -rf "$T"
