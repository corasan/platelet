#!/bin/sh
# Installs platelet, or updates it:
#   curl -fsSL https://raw.githubusercontent.com/corasan/platelet/main/install.sh | sh
#
# It puts one file into ~/.local/bin and changes nothing else.
#   PLATELET_BIN=DIR        another folder
#   PLATELET_VERSION=0.1.0  a certain version instead of the newest
#   PLATELET_FROM=URL       another place with the downloads and SHA256SUMS
set -eu

fail() { printf 'platelet: %s\n' "$*" >&2; exit 1; }

sum_of() {
    if command -v sha256sum >/dev/null 2>&1; then sha256sum "$1"; else shasum -a 256 "$1"; fi | cut -d' ' -f1
}

# Everything is in a function, so that a download that breaks off runs nothing.
main() {
    system=$(uname -s)
    chip=$(uname -m)
    # A terminal that runs under Rosetta says x86_64 on an Apple chip.
    if [ "$system" = Darwin ] && [ "$(sysctl -n hw.optional.arm64 2>/dev/null || true)" = 1 ]; then chip=arm64; fi
    case "$system $chip" in
        "Linux x86_64" | "Linux amd64") name=platelet-linux-x64 ;;
        "Linux aarch64" | "Linux arm64") name=platelet-linux-arm64 ;;
        "Darwin arm64") name=platelet-macos-arm64 ;;
        "Darwin x86_64") fail "Intel Macs are not supported, because Blood does not fully support them yet" ;;
        *) fail "there is no download for $system $chip. To build it yourself: https://github.com/corasan/platelet#build-it-yourself" ;;
    esac

    releases=https://github.com/corasan/platelet/releases
    if [ -n "${PLATELET_VERSION:-}" ]; then from=$releases/download/v${PLATELET_VERSION#v}; else from=$releases/latest/download; fi
    from=${PLATELET_FROM:-$from}
    folder=${PLATELET_BIN:-$HOME/.local/bin}

    tmp=$(mktemp -d)
    new=
    trap 'rm -rf "$tmp" ${new:+"$new"}' EXIT
    trap 'exit 1' HUP INT TERM
    curl -fsSL "$from/$name.tar.gz" -o "$tmp/$name.tar.gz" || fail "can't download $from/$name.tar.gz"
    curl -fsSL "$from/SHA256SUMS" -o "$tmp/SHA256SUMS" || fail "can't download $from/SHA256SUMS"
    want=$(awk -v file="$name.tar.gz" '$2 == file { print $1 }' "$tmp/SHA256SUMS")
    [ -n "$want" ] || fail "SHA256SUMS doesn't name $name.tar.gz"
    [ "$(sum_of "$tmp/$name.tar.gz")" = "$want" ] || fail "the download is damaged, its checksum is wrong. Nothing was installed"
    tar -xzf "$tmp/$name.tar.gz" -C "$tmp" platelet

    version=$("$tmp/platelet" version) || fail "the program doesn't start on this computer. Nothing was installed"
    mkdir -p "$folder"
    # First beside the old one, then in its place: a platelet that is running goes on undisturbed.
    new=$folder/.platelet.$$
    cp "$tmp/platelet" "$new"
    chmod 755 "$new"
    mv -f "$new" "$folder/platelet"
    new=

    echo "$version is in $folder/platelet"
    case ":$PATH:" in
        *":$folder:"*) ;;
        *) printf 'Add it to your path:  export PATH="%s:$PATH"\n' "$folder" ;;
    esac
    echo "Start with:           platelet help"
}

main
