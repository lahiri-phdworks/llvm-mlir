# From Characters to Machine Code

Start with book.tex and the four parts under chapters/. Run the commands from this directory. The course uses Python 3, a TeX installation with latexmk, and your existing LLVM checkout and build under $HOME/llvm-project and $HOME/llvm_build.

    latexmk -pdf -halt-on-error -outdir=build book.tex
    ./labs/check.sh

Read build/book.pdf. The lab script expects mlir-tblgen and runs MLIR translation when both mlir-opt and mlir-translate are present. The deliberate dominance error printed by experiment.sh is expected. The test script stops if the broken example passes verification.

The reference files labs/f.ll and labs/f.mlir are plain text examples used by the book. Keep generated outputs under build/ or 01-branches/out/ and out of version control.
