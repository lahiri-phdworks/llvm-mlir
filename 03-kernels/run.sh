#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
LAB_NAME=Lab3
source ../labs/log.sh
L="${LLVM_BUILD:-$HOME/llvm_build}/bin"
for name in gcd stencil dot matmul; do
  d="out/$name"
  mkdir -p "$d"
  lab_step "[$name] Expand structured operations into $d/loops.mlir"
  "$L/mlir-opt" "$name.mlir" --convert-linalg-to-loops --lower-affine -o "$d/loops.mlir"
  lab_step "[$name] Convert loops to blocks in $d/cfg.mlir"
  "$L/mlir-opt" "$d/loops.mlir" --convert-scf-to-cf -o "$d/cfg.mlir"
  lab_step "[$name] Lower vectors and memory descriptors to $d/low.mlir"
  "$L/mlir-opt" "$d/cfg.mlir" --convert-vector-to-llvm --finalize-memref-to-llvm \
    --convert-to-llvm --reconcile-unrealized-casts -o "$d/low.mlir"
  lab_step "[$name] Export and verify $d/kernel.ll"
  "$L/mlir-translate" --mlir-to-llvmir "$d/low.mlir" -o "$d/kernel.ll"
  "$L/opt" -passes=verify -disable-output "$d/kernel.ll"
  lab_step "[$name] Build native shared library $d/kernel.so"
  "$L/clang" -Wno-override-module -O2 -fPIC -shared "$d/kernel.ll" -o "$d/kernel.so"
done
lab_step "Run native kernels against deterministic Python references"
python3 kernels.py
