#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build
L="${LLVM_BUILD:-$HOME/llvm_build}/bin"
I="${MLIR_INCLUDE:-$HOME/llvm-project/mlir/include}"
python3 labs/tiny.py llvm 'x + 2 * 3' > build/f.ll
python3 labs/tiny.py mlir 'x + 2 * 3' > build/f.mlir
diff -u labs/f.ll build/f.ll
diff -u labs/f.mlir build/f.mlir
"$L/clang" labs/main.c build/f.ll -o build/f
./build/f > build/results
printf 'f(0) = 6\nf(1) = 7\nf(2) = 8\nf(3) = 9\n' | diff - build/results
for bad in 'x @ 3' '1 2' 'x*(2' 'x+*3' 'y' '4294967296'; do
  if python3 labs/tiny.py llvm "$bad" > /dev/null 2>&1; then exit 1; fi
done
"$L/clang++" labs/remove_zero.cpp $("$L/llvm-config" --cxxflags --ldflags --libs core irreader --system-libs) -o build/remove_zero
python3 labs/tiny.py llvm '(x+0)+0' > build/z.ll
build/remove_zero build/z.ll > build/clean.ll
grep -F 'ret i32 %x' build/clean.ll
"$L/mlir-tblgen" -I "$I" -gen-op-decls labs/Square.td -o build/Square.h.inc
./01-branches/run.sh
./01-branches/experiment.sh
if [[ -x "$L/mlir-opt" && -x "$L/mlir-translate" ]]; then
  "$L/mlir-opt" labs/sum.mlir --convert-scf-to-cf -o build/cfg.mlir
  "$L/mlir-opt" build/f.mlir --convert-to-llvm -o build/low.mlir
  "$L/mlir-translate" --mlir-to-llvmir build/low.mlir -o build/via.ll
  "$L/clang" labs/main.c build/via.ll -o build/via
  ./build/via | diff - build/results
fi
echo 'Available checks passed'
