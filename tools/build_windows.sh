#!/bin/sh
# Builds the Windows download: sh tools/build_windows.sh <Godot console executable>
# Needs Godot's Windows export template (Editor > Manage Export Templates).
# Opens a Godot window for a moment, because shaders can't be prepared without one.
set -eu
godot=$1
cd "$(dirname "$0")/.."
version=$(sed -n 's/^config\/version="\(.*\)"/\1/p' project.godot)
name="Monsterland-$version-windows"
folder="build/$name"
mkdir -p "$folder"
touch build/.gdignore

"$godot" --path . --export-release Windows "$folder/Monsterland.exe"
"$godot" --headless --path . --script res://scripts/tools/write_licenses.gd -- "$folder/LICENSES-Godot.txt"
cp CREDITS.md "$folder/CREDITS.txt"
cp assets/fonts/Alegreya-OFL.txt assets/fonts/AlegreyaSans-OFL.txt "$folder/"
cp tools/windows_readme.txt "$folder/README.txt"

python - "$name" <<'PY'
import sys, zipfile, hashlib, pathlib
name = sys.argv[1]
target = pathlib.Path("build", name + ".zip")
with zipfile.ZipFile(target, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as archive:
    for file in sorted(pathlib.Path("build", name).iterdir()):
        archive.write(file, f"{name}/{file.name}")
print(target, f"{target.stat().st_size / 1e6:.0f} MB", "SHA-256", hashlib.sha256(target.read_bytes()).hexdigest())
PY
