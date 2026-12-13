#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p out
B="$HOME/llvm_build"
S="$HOME/llvm-project"
if [[ -x out/lower && out/lower -nt lower.cpp && out/lower -nt build.sh ]]; then exit 0; fi
"$B/bin/clang++" $("$B/bin/llvm-config" --cxxflags) -I"$S/mlir/include" \
  -I"$B/tools/mlir/include" lower.cpp -fuse-ld=lld -Wl,--strip-debug \
  -Wl,--start-group "$B"/lib/libMLIR*.a \
  $("$B/bin/llvm-config" --ldflags --libs all --system-libs) \
  -Wl,--end-group -o out/lower
