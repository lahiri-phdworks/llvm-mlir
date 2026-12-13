#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
LAB_NAME=Driver
source ../labs/log.sh
mkdir -p out
B="${LLVM_BUILD:-$HOME/llvm_build}"
I="${MLIR_INCLUDE:-$HOME/llvm-project/mlir/include}"
if [[ -x out/lower && out/lower -nt lower.cpp && out/lower -nt build.sh ]]; then lab_step "Reusing out/lower"; exit 0; fi
lab_step "Compiling lower.cpp and linking MLIR libraries"
"$B/bin/clang++" $("$B/bin/llvm-config" --cxxflags) -I"$I" \
  -I"$B/tools/mlir/include" lower.cpp -fuse-ld=lld -Wl,--strip-debug \
  -Wl,--start-group "$B"/lib/libMLIR*.a \
  $("$B/bin/llvm-config" --ldflags --libs all --system-libs) \
  -Wl,--end-group -o out/lower
