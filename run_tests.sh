#!/usr/bin/env bash
# Run the deterministic-sim GdUnit4 tests headless.
#
# GdUnit4 v5 blocks headless mode because UI InputEvents aren't transported there.
# Our sim tests are pure (no nodes/input), so --ignoreHeadlessMode is safe. Do NOT
# rely on this for scene/input tests — those need a real windowed run.
#
# Usage:
#   ./run_tests.sh                       # run everything under res://test
#   ./run_tests.sh res://test/foo_test.gd  # run one suite
set -euo pipefail
GODOT="/Applications/Godot.app/Contents/MacOS/Godot"
TARGET="${1:-res://test}"
# Ensure new class_name scripts are registered in the global class cache first.
"$GODOT" --headless --path . --import >/dev/null 2>&1 || true
"$GODOT" --headless --path . \
	-s res://addons/gdUnit4/bin/GdUnitCmdTool.gd \
	--ignoreHeadlessMode -a "$TARGET"
