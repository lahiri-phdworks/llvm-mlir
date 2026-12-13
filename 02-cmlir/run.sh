#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
L="${LLVM_BUILD:-$HOME/llvm_build}/bin"
./build.sh
for source in examples/*.cm; do
  dir="out/$(basename "$source" .cm)"
  mkdir -p "$dir"
  python3 cmlir.py "$source" > "$dir/source.mlir"
  diff -u "${source%.cm}.mlir" "$dir/source.mlir"
  out/lower "$dir/source.mlir" "$dir/cfg.mlir" "$dir/low.mlir" > "$dir/f.ll"
  "$L/opt" -passes=verify -disable-output "$dir/f.ll"
  "$L/clang" -Wno-override-module -O2 driver.c "$dir/f.ll" -o "$dir/f"
done
python3 test.py
sed 's/ -> (i32) : i32 {/ -> (i32) {/' out/squares/source.mlir > out/bad.mlir
if out/lower out/bad.mlir out/bad.cfg out/bad.low > /dev/null 2>out/bad.log; then
  echo 'Invalid induction type unexpectedly accepted' >&2
  exit 1
fi
grep -q 'index' out/bad.log
echo 'MLIR rejected the incorrect loop type as expected'
