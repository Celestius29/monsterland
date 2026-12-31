#!/bin/sh
# Runs every test suite headless, split into parts that run side by side.
# Usage, from the project folder: tools/run_tests.sh <godot console executable> <log folder> [how many at once]
# Every part plays the game in real time. A computer that cannot keep up fails tests that are
# fine, so ask for fewer at once on a laptop that runs on its battery.
G="${1:?Give the path of the Godot console executable}"
L="${2:?Give a folder for the logs}"
AT_ONCE="${3:-21}"
mkdir -p "$L"
rm -f "$L"/*_[0-9]*.txt
"$G" --headless --path . --import > "$L/import.log" 2>&1
export G L
# Suite and number of parts, the longest first.
for entry in "opening 4" "fighting 4" "game 5" "movement 2" "screens 2" "creative 1" "player_foundation 3" "rules 2"; do
	set -- $entry
	for part in $(seq "$2"); do echo "$1 $part $2"; done
done | xargs -P "$AT_ONCE" -L 1 sh -c '
	timeout 150 "$G" --headless --path . "res://tests/test_$0.tscn" -- --shard=$1/$2 > "$L/$0_$1.txt" 2>&1 < /dev/null
	echo "exit $?" >> "$L/$0_$1.txt"'
cd "$L" || exit 1
grep -H "checks,\|^exit" *_[0-9]*.txt
grep -h "WARNING" *_[0-9]*.txt | sort | uniq -c
if grep -H "FAIL\|ERROR" *_[0-9]*.txt; then exit 1; fi
if grep -l "^exit [1-9]" *_[0-9]*.txt; then exit 1; fi
echo "All tests passed. Warnings about a damaged file, an unknown species and a newer save are expected."
