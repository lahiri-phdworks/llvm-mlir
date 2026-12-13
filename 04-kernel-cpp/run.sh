#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
LAB_NAME=Lab4
source ../labs/log.sh
B="${LLVM_BUILD:-$HOME/llvm_build}"
I="${MLIR_INCLUDE:-$HOME/llvm-project/mlir/include}"
lab_step "Configure C++ drivers with $B/bin/clang++"
cmake -S . -B out -G Ninja -DLLVM_BUILD="$B" -DMLIR_INCLUDE="$I" \
  -DCMAKE_CXX_COMPILER="$B/bin/clang++" -DCMAKE_BUILD_TYPE=RelWithDebInfo
flags=()
if [[ ${LAB_DEBUG:-0} == 1 ]]; then flags+=(--verbose); fi
lab_step "Build four kernels and link the C++ programs"
cmake --build out "${flags[@]}"
lab_step "Compare native results with C++ references"
ctest --test-dir out --output-on-failure --verbose
lab_step "Run the four examples"
out/driver
