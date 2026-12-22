#!/usr/bin/env bash
# Runs ON the Runpod pod (tools/gpu/runpod_job.py copies it to /job and runs it over SSH, #1411).
# `pod_job.sh setup`: everything but the request (a live game, #1853: live_relay.py starts it).
# /job/bundle.tar.zst: the project, imported, with its native plugin, and Godot at _godot/godot.
# /job/request.txt: the job, in tools/lab_film.py's request format (see tools/gpu_render.py).
# Out: /job/out (the request's files, replies.jsonl with each command's time, pod.txt: the GPU and
# how Vulkan reached it). The pod has no secrets; it's terminated when this returns.
set -uo pipefail
OUT=/job/out
mkdir -p "$OUT"
exec > >(tee -a "$OUT/pod_log.txt") 2>&1
t0=$(date +%s)
say() { echo "pod: $(( $(date +%s) - t0 ))s $*"; }

say "packages"
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq >/dev/null 2>&1
apt-get install -y -qq --no-install-recommends xvfb xauth libvulkan1 vulkan-tools ffmpeg zstd python3 \
	python3-numpy python3-pil libxcursor1 libxinerama1 libxrandr2 libxi6 libgl1 libegl1 \
	libfontconfig1 libasound2 libpulse0 fonts-dejavu-core >/dev/null 2>&1 || say "apt failed"

# NVIDIA's Vulkan driver: the container toolkit mounts it when the pod asks for every driver
# capability (NVIDIA_DRIVER_CAPABILITIES=all); its ICD file isn't always there, so write one.
if ! ls /usr/share/vulkan/icd.d/nvidia_icd.json /etc/vulkan/icd.d/nvidia_icd.json >/dev/null 2>&1; then
	lib=$(ldconfig -p | awk '/libGLX_nvidia.so.0/ {print $NF; exit}')
	if [ -n "$lib" ]; then
		mkdir -p /usr/share/vulkan/icd.d
		printf '{"file_format_version":"1.0.0","ICD":{"library_path":"%s","api_version":"1.3.0"}}\n' "$lib" \
			> /usr/share/vulkan/icd.d/nvidia_icd.json
		say "wrote the NVIDIA ICD ($lib)"
	else
		say "no libGLX_nvidia: the driver's graphics libraries weren't mounted"
	fi
fi
{
	echo "## nvidia-smi"; nvidia-smi --query-gpu=name,driver_version,memory.total --format=csv 2>&1
	echo "## driver libraries"; ldconfig -p | grep -E 'nvidia|libvulkan' | awk '{print $1}' | sort -u
	echo "## vulkaninfo"; vulkaninfo --summary 2>&1 | grep -E 'deviceName|driverName|apiVersion|driverInfo' | head -12
	echo "## cpu"; nproc; grep -m1 'model name' /proc/cpuinfo
} > "$OUT/pod.txt" 2>&1
cat "$OUT/pod.txt"

say "presenting to a virtual screen (vkcube under xvfb)"
if timeout 60 xvfb-run -a -s "-screen 0 1280x720x24" vkcube --c 120 >"$OUT/vkcube.txt" 2>&1; then
	echo "present: xvfb ok" | tee -a "$OUT/pod.txt"
else
	echo "present: xvfb FAILED ($(tail -2 "$OUT/vkcube.txt" | tr '\n' ' '))" | tee -a "$OUT/pod.txt"
fi

# One screen for the whole job: golden_check, @shots and @godot draw on it (bridge.py makes its own; xvfb-run -a starts at :99).
Xvfb :42 -screen 0 1920x1080x24 -nolisten tcp >"$OUT/xvfb.txt" 2>&1 &
export DISPLAY=:42
sleep 2
[ -e /tmp/.X11-unix/X42 ] && say "screen :42 up" || say "screen :42 DIDN'T START: $(tail -3 "$OUT/xvfb.txt")"

if [ -f /job/bundle.tar.zst ]; then
	say "unpacking the game"
	mkdir -p /job/game
	tar --zstd -xf /job/bundle.tar.zst -C /job/game
	export GODOT=/job/game/_godot/godot
	chmod +x "$GODOT"
	echo "## godot"; "$GODOT" --version | tee -a "$OUT/pod.txt"
	ls -d /job/game/.godot /job/game/addons/saltcreek_native/bin/*.so 2>&1 | tee -a "$OUT/pod.txt"
	if [ "${1:-}" = "setup" ]; then
		# A live game (#1853, live_relay.py): set up only; the relay starts the game with its bridge.
		echo "## memory"; free -g | tee -a "$OUT/pod.txt"
		grep -q "present: xvfb ok" "$OUT/pod.txt" || { say "no Vulkan surface"; exit 3; }
		say "set up for a live game"
		exit 0
	fi
	if ! grep -q "present: xvfb ok" "$OUT/pod.txt"; then
		# Every request needs the GPU's screen (#1855; a render without it drew in software for its whole hour,
		# #2127): runpod_job.py tries one more pod (as a live game does).
		say "no Vulkan surface"
		exit 3
	fi
	say "the request"
	cd /job/game
	LAB_FILM_OUT="$OUT" python3 tools/lab_film.py /job/request.txt
	rc=$?
	cp -f build/bridge/godot*.log "$OUT/" 2>/dev/null || true
	# The game's own crash and freeze notes, if it died (#2168: a freeze its guard ended read as a crash).
	cp -f "$HOME/.local/share/godot/app_userdata/Salt Creek/blackbox/"*.txt "$OUT/" 2>/dev/null || true
else
	say "no bundle: a probe only"
	rc=0
fi
say "done ($rc)"
exit $rc
