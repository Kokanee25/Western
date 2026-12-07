#!/usr/bin/env bash
# Before and after as a film (#1413): the takes clean_takes.sh made, as captured beside cleaned,
# rendered on the game's men (tools/mocap/film.gd, lavapipe is fine: ~1 s a frame) and cut to mp4.
#   tools/mocap/film.sh build/mocap/<date> [--only=a,b] [--man=bold_cowboy_s3_talking]
# Writes build/mocap/<date>/film/before_after.mp4 and game_check.txt (each clip's feet measured
# in the game). The clean clips are read from build/mocap/<date>/clean, else assets/animations/mocap/<date>.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
WORK="${1:?usage: film.sh build/mocap/<date> [--only=a,b]}"; shift
WORK="$(cd "$WORK" && pwd)"
CLEAN="$WORK/clean"
[ -d "$CLEAN" ] || CLEAN="$ROOT/assets/animations/mocap/$(basename "$WORK")"
OUT="$WORK/film"
rm -rf "$OUT/frames"; mkdir -p "$OUT"
GODOT="${GODOT:-$(command -v godot || echo "$HOME/godot/godot")}"
cd "$ROOT"
xvfb-run -a "$GODOT" --path . --rendering-driver vulkan --fixed-fps 60 -s res://tools/mocap/film.gd -- \
  --raw="$WORK/raw" --clean="$CLEAN" --out="$OUT" "$@" > "$OUT/film.log" 2>&1 || { tail -20 "$OUT/film.log"; exit 1; }
ffmpeg -y -loglevel error -framerate 30 -i "$OUT/frames/%05d.png" -c:v libx264 -pix_fmt yuv420p -crf 23 "$OUT/before_after.mp4"
cat "$OUT/game_check.txt"
echo "film: $OUT/before_after.mp4"
