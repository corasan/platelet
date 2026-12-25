#!/bin/sh
# Checks and builds build/platelet. Prints nothing when all is well.
# With a target it builds for another system: tools/build.sh x86_64-unknown-linux-musl
set -e
cd "$(dirname "$0")/.."
export PATH="$HOME/.blood/bin:$PATH"
quiet() { said=$("$@" 2>&1) || { printf '%s\n' "$said" | grep -v "^ok" | head -"${LINES_MAX:-40}"; exit 1; }; }
quiet blood pkg fetch
quiet blood run tools/embed.blood
quiet blood check
quiet blood build --release ${1:+--target "$1"} -o build/platelet
