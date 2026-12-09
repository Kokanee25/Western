#!/usr/bin/env bash
# A folder of Sean's takes into clean clips the game plays, in one command (#1413; docs/MOCAP.md
# "Cleaning takes"):
#   tools/mocap/clean_takes.sh assets/mocap/raw/2026-12-14 [--out=assets/animations/mocap] [--only=a,b]
# 1. Blender retargets every take as captured (tools/mocap/retarget_takes.py) -> build/mocap/<date>/raw/
# 2. the game's cleanup (tools/mocap/mocap_clean.gd, headless Godot) -> --out (default
#    assets/animations/mocap/<date>/; MotionClip plays them as "mocap/<date>/<name>")
# 3. the report: build/mocap/<date>/report.json, one line a take printed.
# 4. each clean take baked per body build (tools/mocap/bake_builds.gd, #1697): <name>@<build>.json
#    beside it, the builds' numbers in build/mocap/<date>/builds.json.
# Blender: $BPY, else the Studio's venv (~/.venvs/studio, tools/setup.sh there) or ~/.venvs/bpy.
# The film of before and after: tools/mocap/film.sh (same folder).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
SRC="${1:?usage: clean_takes.sh assets/mocap/raw/<date> [--out=DIR] [--only=a,b]}"; shift
SRC="$(cd "$SRC" && pwd)"
DATE="$(basename "$SRC")"
OUT="$ROOT/assets/animations/mocap/$DATE"
ONLY=""
for a in "$@"; do
  case "$a" in
    --out=*) OUT="${a#--out=}" ;;
    --only=*) ONLY="$a" ;;
  esac
done
WORK="$ROOT/build/mocap/$DATE"
BPY="${BPY:-}"
for p in "$HOME/.venvs/studio/bin/python" "$HOME/.venvs/bpy/bin/python"; do
  [ -z "$BPY" ] && [ -x "$p" ] && "$p" -c "import bpy" 2>/dev/null && BPY="$p"
done
[ -n "$BPY" ] || { echo "no Python with bpy: run the Studio's tools/setup.sh, or set BPY"; exit 1; }
GODOT="${GODOT:-$(command -v godot || echo "$HOME/godot/godot")}"
mkdir -p "$WORK"
echo "== retarget ($SRC -> $WORK/raw)"
"$BPY" "$ROOT/tools/mocap/retarget_takes.py" "$SRC" --work="$WORK" $ONLY > "$WORK/retarget.log" 2>&1 || { tail -20 "$WORK/retarget.log"; exit 1; }
grep -E '^[A-Za-z0-9_]+: ' "$WORK/retarget.log" || true
echo "== clean ($WORK/raw -> $OUT)"
cd "$ROOT"
"$GODOT" --headless -s res://tools/mocap/clean_clips.gd -- --in="$WORK/raw" --out="$OUT" \
  --report="$WORK/report.json" --notes="$SRC/notes.json" $ONLY 2>&1 | grep -vE '^(Godot Engine|$)' | tee "$WORK/clean.log"
echo "== builds (each take baked for thin, stocky, heavy)"
"$GODOT" --headless -s res://tools/mocap/bake_builds.gd -- --in="$OUT" --report="$WORK/builds.json" \
  --notes="$SRC/notes.json" $ONLY 2>&1 | grep -vE '^(Godot Engine|Initialize|$)' | tee "$WORK/builds.log"
echo "report: $WORK/report.json, builds: $WORK/builds.json"
