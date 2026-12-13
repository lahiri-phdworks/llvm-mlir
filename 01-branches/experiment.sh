#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
[[ -f out/ssa.ll ]] || ./run.sh
sed 's/ret i32 %y.0/ret i32 %add/' out/ssa.ll > out/broken.ll
if "${LLVM_BUILD:-$HOME/llvm_build}/bin/opt" -passes=verify -disable-output out/broken.ll 2>out/error.txt; then
  echo "Expected a verifier error"
  exit 1
fi
cat out/error.txt
grep -q 'does not dominate' out/error.txt
