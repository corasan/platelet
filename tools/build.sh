#!/bin/sh
# Checks and builds build/platelet, or build/platelet.exe on Windows. Prints nothing when all is well.
# With a target it builds for another system: tools/build.sh x86_64-unknown-linux-musl
set -e
cd "$(dirname "$0")/.."
export PATH="$HOME/.blood/bin:$PATH"
quiet() { said=$("$@" 2>&1) || { printf '%s\n' "$said" | grep -v "^ok" | head -"${LINES_MAX:-40}"; exit 1; }; }
program=build/platelet
case "$(uname -s)" in
    MINGW* | MSYS*)
        program=build/platelet.exe
        # Blood links to vcruntime140.dll, which a fresh Windows doesn't have. The linker also reads this
        # variable, and takes that part from the libraries that go into the program instead.
        export LINK="libcmt.lib libvcruntime.lib /NODEFAULTLIB:libucrt.lib"
        ;;
esac
quiet blood pkg fetch
quiet blood run tools/embed.blood
quiet blood check
quiet blood build --release ${1:+--target "$1"} -o "$program"
