#!/bin/bash
# SPDX-FileCopyrightText: 2026 James Yean
# SPDX-License-Identifier: BSD-3-Clause
set -euo pipefail

# Parse arguments
binary=""
plist=""
out=""

while [[ $# -gt 0 ]]; do
    case "$1" in
        --binary) binary="$2"; shift 2 ;;
        --plist)  plist="$2";  shift 2 ;;
        --out)    out="$2";    shift 2 ;;
        *) echo "Unknown arg: $1"; exit 1 ;;
    esac
done

if [[ -z "$binary" || -z "$plist" || -z "$out" ]]; then
    echo "Usage: $0 --binary <path> --plist <path> --out <app-bundle-path>"
    exit 1
fi

echo "==> Assembling app bundle: $out"

rm -rf "$out"
mkdir -p "$out/Contents/MacOS"

cp "$binary" "$out/Contents/MacOS/WarpLauncher"
chmod +x "$out/Contents/MacOS/WarpLauncher"
cp "$plist" "$out/Contents/Info.plist"

echo "==> Bundle ready: $out"
