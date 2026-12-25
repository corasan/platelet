#!/bin/sh
# Checks and builds build/platelet. Prints nothing when all is well.
set -e
export PATH="$HOME/.blood/bin:$PATH"
python3 tools/embed.py >/dev/null
blood check 2>&1 | grep -v "^ok" | head -${LINES_MAX:-40}
blood build --release -o build/platelet 2>&1 | grep -v "^ok" | tail -5
