#!/bin/sh
# Packs build/platelet for a release: tools/pack.sh linux-x64 writes dist/platelet-linux-x64.tar.gz
set -eu
cd "$(dirname "$0")/.."
mkdir -p dist/files
cp build/platelet LICENSE README.md dist/files/
# On a Mac, tar would add files with Finder details without this.
COPYFILE_DISABLE=1 tar -czf "dist/platelet-$1.tar.gz" -C dist/files platelet LICENSE README.md
rm -r dist/files
