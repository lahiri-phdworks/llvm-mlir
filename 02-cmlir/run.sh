#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
LAB_NAME=Lab2
source ../labs/log.sh
L="${LLVM_BUILD:-$HOME/llvm_build}/bin"
lab_step "Prepare the MLIR lowering driver using $L"
./build.sh
for source in examples/*.cm; do
  dir="out/$(basename "$source" .cm)"
  mkdir -p "$dir"
  lab_step "Parse $source and compare $dir/source.mlir with the reference"
  python3 cmlir.py "$source" > "$dir/source.mlir"
  diff -u "${source%.cm}.mlir" "$dir/source.mlir"
  lab_step "Lower through $dir/cfg.mlir and $dir/low.mlir to $dir/f.ll"
  out/lower "$dir/source.mlir" "$dir/cfg.mlir" "$dir/low.mlir" > "$dir/f.ll"
  lab_step "Verify IR, then link $dir/f with the C harness"
  "$L/opt" -passes=verify -disable-output "$dir/f.ll"
  "$L/clang" -Wno-override-module -O2 driver.c "$dir/f.ll" -o "$dir/f"
done
lab_step "Compare compiled functions with independent Python formulas"
python3 test.py
lab_step "Negative test. Expect an index type mismatch in out/bad.log"
sed 's/ -> (i32) : i32 {/ -> (i32) {/' out/squares/source.mlir > out/bad.mlir
if out/lower out/bad.mlir out/bad.cfg out/bad.low > /dev/null 2>out/bad.log; then
  echo 'Invalid induction type unexpectedly accepted' >&2
  exit 1
fi
cat out/bad.log
grep -q 'index' out/bad.log
echo 'MLIR rejected the incorrect loop type as expected'
