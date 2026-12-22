#!/bin/bash
# Builds build/Fleet-<version>-Linux.zip. Needs Godot 4.8 with its Linux export template.
set -euo pipefail
cd "$(dirname "$0")/.."
VERSION=$(sed -n 's/^config\/version="\(.*\)"/\1/p' game/project.godot)
grep -q "const VERSION := \"$VERSION\"" game/main.gd || { echo "main.gd and project.godot disagree on the version"; exit 1; }
[ -f "docs/changelog/$VERSION.md" ] || { echo "docs/changelog/$VERSION.md is missing"; exit 1; }
mkdir -p build
rm -rf build/Fleet "build/Fleet-$VERSION-Linux.zip"
mkdir -p build/Fleet
godot --headless --path game --import
godot --headless --path game --export-release Linux ../build/Fleet/Fleet.x86_64
[ -s build/Fleet/Fleet.x86_64 ]
godot --headless --path game -s res://tests/licenses.gd -- "$PWD/build/Fleet/LICENSES.txt"
sed "s/{VERSION}/$VERSION/" release/README.txt > build/Fleet/README.txt
cp release/install-fleet.sh build/Fleet/
cp -r release/steam-art build/Fleet/steam-art
chmod +x build/Fleet/Fleet.x86_64 build/Fleet/install-fleet.sh
(cd build && python3 - "Fleet-$VERSION-Linux.zip" <<'PY'
import os, sys, zipfile
with zipfile.ZipFile(sys.argv[1], "w", zipfile.ZIP_DEFLATED) as z:
    for root, _, files in os.walk("Fleet"):
        for f in sorted(files):
            z.write(os.path.join(root, f))
PY
)
echo "build/Fleet-$VERSION-Linux.zip"
