#!/bin/sh
# The Rust structure core held to Godot (#2321; README.md here): each building captured in Godot, then
# the core run on the capture. One building at a time.
#   tools/structure_core/run.sh [saloon_b hotel barber ...]
set -e
cd "$(dirname "$0")/../.."
OUT=build/structure_core
export CARGO_TARGET_DIR="$PWD/build/structure_core_host"
(cd tools/structure_core/host && CARGO_NET_GIT_FETCH_WITH_CLI=true cargo build --release --quiet)
for b in ${@:-saloon_b hotel barber}; do
	mkdir -p "$OUT/$b"
	godot --headless --fixed-fps 60 -s res://tools/structure_core/capture.gd -- --only="$b" --out="$OUT" > "$OUT/$b/capture.log" 2>&1 \
		|| { echo "$b: the capture failed, see $OUT/$b/capture.log"; exit 1; }
	grep -c "ERROR" "$OUT/$b/capture.log" | sed "s/^/$b: errors in the capture's log: /"
	"$CARGO_TARGET_DIR/release/structure-core-host" "$OUT/$b" "$OUT/$b/report.json" > /dev/null
done
python3 tools/structure_core/table.py "$OUT" ${@:-saloon_b hotel barber}
