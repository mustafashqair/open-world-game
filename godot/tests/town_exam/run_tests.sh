#!/usr/bin/env bash
# Run from the godot/ project root:  GODOT=/path/Godot_v4.7-stable_linux.x86_64 bash tests/town_exam/run_tests.sh
set -u
G="${GODOT:-godot}"
mkdir -p logs
overall=0
for n in fixed_sim horse npc wolf save_daycycle work_queue all; do
  timeout 55 "$G" --headless --path . -s "res://tests/town_exam/test_$n.gd" > "logs/$n.log" 2>&1
  code=$?
  python3 tests/town_exam/log_gate.py "logs/$n.log" "$code" || overall=1
done
exit $overall
