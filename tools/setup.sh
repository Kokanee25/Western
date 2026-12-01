#!/usr/bin/env bash
# One setup for a fresh container (#1328): Godot 4.7.2 (the version build.yml pins), the native
# plugin built and copied to addons/saltcreek_native/bin/, and the project import. Safe to run
# twice: each step is skipped when it's already done. Without the plugin the game quietly falls
# back to its slower script versions and the valley runs out of memory, so the valley and the
# bench tools now refuse to start without it (src/debug/native_guard.gd).
#   tools/setup.sh            everything
#   tools/setup.sh --no-import   skip the import (a CI job that imports itself)
set -euo pipefail

GODOT_VERSION="4.7.2"   # bump with .github/workflows/*.yml (tests/test_setup_script.gd checks they agree)
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
GODOT_DIR="${GODOT_DIR:-$HOME/godot}"   # the same place CI caches it
PLUGIN="$ROOT/addons/saltcreek_native"
do_import=1
[ "${1:-}" = "--no-import" ] && do_import=0

say() { printf 'setup: %s\n' "$*"; }

# 1. Godot, on the PATH as `godot`.
if command -v godot >/dev/null 2>&1 && godot --version 2>/dev/null | grep -q "^${GODOT_VERSION}"; then
	say "Godot $GODOT_VERSION already installed ($(command -v godot))"
else
	if [ ! -x "$GODOT_DIR/godot" ]; then
		say "downloading Godot $GODOT_VERSION to $GODOT_DIR"
		mkdir -p "$GODOT_DIR"
		tmp="$(mktemp -d)"
		name="Godot_v${GODOT_VERSION}-stable_linux.x86_64"
		curl -fsSL -o "$tmp/g.zip" "https://github.com/godotengine/godot/releases/download/${GODOT_VERSION}-stable/${name}.zip"
		unzip -q -o "$tmp/g.zip" -d "$tmp"
		mv "$tmp/$name" "$GODOT_DIR/godot"
		chmod +x "$GODOT_DIR/godot"
		rm -rf "$tmp"
	fi
	if [ -w /usr/local/bin ]; then
		ln -sf "$GODOT_DIR/godot" /usr/local/bin/godot
	else
		mkdir -p "$HOME/.local/bin" && ln -sf "$GODOT_DIR/godot" "$HOME/.local/bin/godot"
		case ":$PATH:" in *":$HOME/.local/bin:"*) ;; *) say "add $HOME/.local/bin to PATH";; esac
	fi
	say "Godot $("$GODOT_DIR/godot" --version | head -1)"
fi

# 2. The native plugin (Linux library; Windows and macOS are CI's). Cargo's own cache makes a
# second run a no-op; the copy is skipped when the library in bin/ is already the newest.
if ! command -v cargo >/dev/null 2>&1; then
	say "cargo not found: install Rust (https://rustup.rs) and run this again" >&2
	exit 1
fi
say "building the native plugin (first build takes a few minutes)"
(cd "$PLUGIN" && cargo build --release)
mkdir -p "$PLUGIN/bin"
lib="$PLUGIN/target/release/libsaltcreek_native.so"
if [ ! -f "$lib" ]; then
	say "the build made no libsaltcreek_native.so" >&2
	exit 1
fi
if ! cmp -s "$lib" "$PLUGIN/bin/libsaltcreek_native.so"; then
	cp "$lib" "$PLUGIN/bin/libsaltcreek_native.so"
	say "copied the library to addons/saltcreek_native/bin/"
else
	say "addons/saltcreek_native/bin/ already has this build"
fi

# 3. The import (after the library is in place, so the plugin's classes are known).
if [ "$do_import" = 1 ]; then
	say "importing the project"
	(cd "$ROOT" && godot --headless --import >/dev/null 2>&1 || true)
	say "import done"
fi
say "ready: native plugin $(ls -la "$PLUGIN/bin/libsaltcreek_native.so" | awk '{print $5}') bytes"
