#!/usr/bin/env bash
# Footfall (#1760): the town lived headless, every step inside a building logged, baked into each floor's
# footfall map (assets/textures/footfall/), then imported. Re-run after rooms, furniture or routines change.
#   tools/footfall.sh [--days=100] [--seed=1] [--only=saloon_b,undertaker] [--proposed=0]
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build/footfall
godot --headless --fixed-fps 60 -s res://tools/footfall.gd -- "$@" > build/footfall/run.log 2>&1 || { tail -30 build/footfall/run.log; exit 1; }
godot --headless --import > build/footfall/import.log 2>&1 || true
cat build/footfall/report.md
