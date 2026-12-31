#!/bin/sh
# Runs every test suite headless, split into parallel processes.
# Usage, from the project folder: tools/run_tests.sh <godot console executable> <log folder>
G="${1:?Give the path of the Godot console executable}"
L="${2:?Give a folder for the logs}"
mkdir -p "$L"
"$G" --headless --path . --import > "$L/import.log" 2>&1
run() {
	timeout 100 "$G" --headless --path . "res://tests/test_$1.tscn" -- --shard=$2/$3 > "$L/$1_$2.txt" 2>&1
	echo "exit $?" >> "$L/$1_$2.txt"
}
for i in 1 2; do run rules $i 2 & done
for i in 1 2 3; do run player_foundation $i 3 & done
for i in 1 2 3 4 5; do run game $i 5 & done
for i in 1 2 3 4; do run fighting $i 4 & done
for i in 1 2 3 4; do run opening $i 4 & done
wait
cd "$L" || exit 1
grep -H "checks,\|^exit" rules_*.txt player_foundation_*.txt game_*.txt fighting_*.txt opening_*.txt
grep -h "WARNING" rules_*.txt player_foundation_*.txt game_*.txt fighting_*.txt opening_*.txt | sort | uniq -c
if grep -h "FAIL\|ERROR" rules_*.txt player_foundation_*.txt game_*.txt fighting_*.txt opening_*.txt; then exit 1; fi
if grep -l "^exit [1-9]" rules_*.txt player_foundation_*.txt game_*.txt fighting_*.txt opening_*.txt; then exit 1; fi
echo "All tests passed. Warnings about a damaged file, an unknown species and a newer save are expected."
