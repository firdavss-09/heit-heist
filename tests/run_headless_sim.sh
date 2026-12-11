#!/usr/bin/env bash
# HEAT & HEIST headless simulation runner.
# Runs 2 full game cycles with 4 AI bots, headless, no GPU.
# Exits 0 only if every assert in tests/headless_sim.gd passes.
# No /tmp usage: the log goes to tests/sim_log.txt inside the project.
set -u

GODOT="${GODOT_BIN:-$HOME/tools/godot/godot}"
PROJECT="$HOME/workspace/heat-heist"
LOG="$PROJECT/tests/sim_log.txt"

if [ ! -x "$GODOT" ]; then
    echo "FAIL: Godot binary not found or not executable: $GODOT"
    exit 1
fi
if [ ! -f "$PROJECT/project.godot" ]; then
    echo "FAIL: project.godot not found in $PROJECT"
    exit 1
fi

# First run imports the project and builds the global script class cache
# (needed so GDScript class_name references resolve in the sim script).
"$GODOT" --headless --editor --import --path "$PROJECT" --quit >/dev/null 2>&1

rm -f "$LOG"
"$GODOT" --headless --path "$PROJECT" -s res://tests/headless_sim.gd
EXIT_CODE=$?

echo "--- sim log (last 30 lines) ---"
if [ -f "$LOG" ]; then
    tail -n 30 "$LOG"
else
    echo "(no log file at $LOG)"
fi

if [ "$EXIT_CODE" -eq 0 ] && grep -q "SIM_RESULT: PASS" "$LOG" 2>/dev/null; then
    echo "HEADLESS SIM: PASS"
    exit 0
else
    echo "HEADLESS SIM: FAIL (godot exit=$EXIT_CODE)"
    exit 1
fi
