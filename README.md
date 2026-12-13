# From Characters to Machine Code

[Read the complete PDF](book.pdf) · [Browse the LaTeX source](book.tex) · [Continuous integration](.github/workflows/llvm.yml)

Build a small compiler, follow values through MLIR, and inspect the LLVM IR that runs on your machine. Start with [book.tex](book.tex). Chapters 11–15 introduce MLIR. Chapters 16–18 walk through the cMLIR project.

## Build the book

Run from the repository root with TeX Live, latexmk, TikZ and listings installed.

```sh
latexmk -pdf -halt-on-error -outdir=build book.tex
```

Open `build/book.pdf`. The book uses source listings and checked text examples, so rebuilding the PDF does not require compiling LLVM.

## Two labs

Use the existing source tree at `~/llvm-project` and build at `~/llvm_build`. All commands below start at the root of this learning workspace.

### Lab 1 · Follow a branch from C to SSA

```sh
./01-branches/run.sh
./01-branches/experiment.sh
```

Read [adjust.c](01-branches/adjust.c) and [adjust.mlir](01-branches/adjust.mlir). Trace zero through `01-branches/out/ssa.ll` and compare with `simple.ll`. Explain which incoming edge supplies the phi. The experiment deliberately triggers a dominance error. The first script skips its MLIR path when the standalone tools are absent.

### Lab 2 · Engineer the cMLIR compiler

```sh
./02-cmlir/run.sh
printf '%s\n' -2 0 4 5 | 02-cmlir/out/squares/f
```

Expect 0, 0, 14 and 30. Read the [Python front end](02-cmlir/cmlir.py), [C API and C++ lowering driver](02-cmlir/lower.cpp), [C harness](02-cmlir/driver.c) and [tests](02-cmlir/test.py). The first run links a local driver using Python 3 for the front end, Clang++, llvm-config, ld.lld, MLIR headers and static libraries. This lab works without standalone mlir-opt and mlir-translate. After rebuilding LLVM, run `touch 02-cmlir/lower.cpp` before rerunning the lab to force relinking.

| Example | Predict for x = -2 and 5 | What to inspect |
| --- | --- | --- |
| [Scale](02-cmlir/examples/scale.cm) | -4 and 17 | Order of multiply and add |
| [Squared distance](02-cmlir/examples/distance.cm) | 36 and 1 | Two uses of one SSA result |
| [Absolute value](02-cmlir/examples/absolute.cm) | 2 and 5 | Region yields, join argument and phi |
| [Sum of squares](02-cmlir/examples/squares.cm) | 0 and 30 | Loop-carried state and backedge |

cMLIR is the name of this teaching language. It accepts a restricted C-like syntax with one parameter, local bindings, a final conditional or return, and counted loops with one accumulator. Arithmetic wraps to 32 bits. Comparisons are signed. The precise grammar and limits are in the book.

Inspect `02-cmlir/out/squares/` in order. Start with `source.mlir`, then `cfg.mlir`, `low.mlir`, `f.ll` and the executable `f`. Compare the two incoming values of each phi with the arguments sent by the two branches. Try a new input file outside examples to avoid changing the reference tests.

```sh
cd 02-cmlir
mkdir -p out/own
python3 cmlir.py examples/absolute.cm > out/own/source.mlir
out/lower out/own/source.mlir out/own/cfg.mlir out/own/low.mlir > out/own/f.ll
"$HOME/llvm_build/bin/clang" driver.c out/own/f.ll -o out/own/f
printf '%s\n' -9 0 7 | out/own/f
```

## Official reading guide

| Question | Reference | Try in this workspace |
| --- | --- | --- |
| How do tokens become an AST? | [LLVM Kaleidoscope](https://llvm.org/docs/tutorial/MyFirstLanguageFrontend/index.html) | Compare precedence climbing with [Tiny](labs/tiny.py). |
| What exactly does an instruction mean? | [LLVM language reference](https://llvm.org/docs/LangRef.html) | Look up phi, select, add and poison. |
| How do I inspect and transform IR? | [LLVM programmer’s manual](https://llvm.org/docs/ProgrammersManual.html) and [opt](https://llvm.org/docs/CommandGuide/opt.html) | Trace uses in [inspect.cpp](01-branches/inspect.cpp). |
| How do I build a language in MLIR? | [Toy compiler tutorial](https://mlir.llvm.org/docs/Tutorials/Toy/) | Compare Toy chapters 2, 5 and 6 with cMLIR. |
| What can an operation contain? | [MLIR language reference](https://mlir.llvm.org/docs/LangRef/) | Locate regions, blocks, values and types. |
| How do I read the four programs? | [Arithmetic](https://mlir.llvm.org/docs/Dialects/ArithOps/), [structured control flow](https://mlir.llvm.org/docs/Dialects/SCFDialect/) and [control flow](https://mlir.llvm.org/docs/Dialects/ControlFlowDialect/) | Track the types of the loop index and the running sum. |
| How does a driver work? | [MLIR C API](https://mlir.llvm.org/docs/CAPI/) and [pass management](https://mlir.llvm.org/docs/PassManagement/) | Identify ownership and the two pass managers. |
| What makes lowering legal? | [Dialect conversion](https://mlir.llvm.org/docs/DialectConversion/) and [LLVM IR target](https://mlir.llvm.org/docs/TargetLLVMIR/) | Compare the LLVM dialect with the exported IR. |
| How do I define an operation? | [Operation definitions](https://mlir.llvm.org/docs/DefiningDialects/Operations/) | Read [Square.td](labs/Square.td) and inspect its generated accessors. |

The online manuals evolve. For exact APIs use the headers and examples in your matching checkout, especially `mlir/examples/toy/`, `mlir/include/mlir-c/IR.h` and `llvm/docs/LangRef.rst`.

## Other book checks

Run `./labs/check.sh` for Tiny, TableGen, the LLVM rewrite and the branch lab. Run the second lab separately. Keep PDFs, build products and native binaries under the ignored build and out directories. The small checked-in .ll and .mlir examples are readable text.

## GitHub Actions

The [LLVM and MLIR workflow](.github/workflows/llvm.yml) runs on pushes, pull requests and manual dispatch. It uses Ubuntu 26.04 packages for LLVM 21 inside a container, checks both standalone MLIR tools, then runs both test scripts. A failure in any required tool, compiler, verifier or result comparison fails the job. No job commits build products.

The scripts default to your local build. Set `LLVM_BUILD` to a different matching prefix and `MLIR_INCLUDE` to the directory containing the mlir and mlir-c headers if using installed libraries. Start with a fresh out directory when switching toolchains.
