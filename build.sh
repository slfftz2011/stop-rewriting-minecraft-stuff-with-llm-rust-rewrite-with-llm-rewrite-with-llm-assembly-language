#!/usr/bin/env bash
# 汇编直出脚本：as + ld，无需 Cargo / rustc / libc
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p build
as --64 -o build/main.o src/main.s
ld -o stop_rewriting build/main.o
echo "[+] built ./stop_rewriting"
./stop_rewriting
