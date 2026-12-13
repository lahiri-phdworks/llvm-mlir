#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
LAB_NAME=Lab1
source ../labs/log.sh
mkdir -p out
L="${LLVM_BUILD:-$HOME/llvm_build}/bin"
lab_step "Generate out/raw.ll with $L/clang"
"$L/clang" -O0 -Xclang -disable-O0-optnone -fno-discard-value-names -S -emit-llvm adjust.c -o out/raw.ll
lab_step "Promote stack slots to SSA, then simplify the CFG"
"$L/opt" -S -verify-each -passes=mem2reg out/raw.ll -o out/ssa.ll
"$L/opt" -S -verify-each -passes=simplifycfg out/ssa.ll -o out/simple.ll
"$L/clang" -O2 -S out/simple.ll -o out/native.s
stages=(raw ssa simple)
if [[ -x "$L/mlir-opt" && -x "$L/mlir-translate" ]]; then
  lab_step "Translate adjust.mlir to out/translated.ll"
  "$L/mlir-opt" adjust.mlir --convert-to-llvm -o out/lowered.mlir
  "$L/mlir-translate" --mlir-to-llvmir out/lowered.mlir -o out/translated.ll
  stages+=(translated)
else
  echo "Skipping MLIR until both local tools are built."
fi
if [[ ! -x out/inspect || inspect.cpp -nt out/inspect ]]; then
  "$L/clang++" inspect.cpp $("$L/llvm-config" --cxxflags --ldflags --libs core irreader --system-libs) -o out/inspect
fi
for stage in "${stages[@]}"; do
  echo "=== $stage ==="
  lab_step "Inspect out/$stage.ll and execute three inputs"
  out/inspect "out/$stage.ll"
  runner="$L/lli"
  for x in -2 0 5; do
    if (( x > 0 )); then expected=$((x+3)); else expected=$((x-3)); fi
    cat "out/$stage.ll" > out/test.ll
    cat >> out/test.ll <<IR
define i32 @main() {
  %got = call i32 @adjust(i32 $x)
  %wrong = icmp ne i32 %got, $expected
  %status = zext i1 %wrong to i32
  ret i32 %status
}
IR
    "$runner" out/test.ll || { echo "Failed at x=$x"; exit 1; }
    echo "PASS adjust($x) = $expected"
  done
done
