#!/bin/sh
# Packs the program for a release: tools/pack.sh linux-x64 writes dist/platelet-linux-x64.tar.gz,
# and tools/pack.sh windows-x64 writes dist/platelet-windows-x64.zip
set -eu
cd "$(dirname "$0")/.."
mkdir -p dist/files
case "$1" in
    windows-*)
        cp build/platelet.exe LICENSE README.md dist/files/
        # The tar that comes with Windows also writes zip files. The one of Git Bash doesn't.
        "$SYSTEMROOT/System32/tar.exe" -a -cf "dist/platelet-$1.zip" -C dist/files platelet.exe LICENSE README.md
        ;;
    *)
        cp build/platelet LICENSE README.md dist/files/
        # On a Mac, tar would add files with Finder details without this.
        COPYFILE_DISABLE=1 tar -czf "dist/platelet-$1.tar.gz" -C dist/files platelet LICENSE README.md
        ;;
esac
rm -r dist/files
