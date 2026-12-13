# From Characters to Machine Code

[Read the complete PDF](book.pdf) · [Browse the LaTeX source](book.tex) · [Continuous integration](.github/workflows/llvm.yml)

Build a small compiler, follow values through MLIR, and inspect the LLVM IR that runs on your machine. Start with [book.tex](book.tex). Chapters 11–15 introduce MLIR. Chapters 16–18 walk through the cMLIR project.

## Build the book

Run from the repository root with TeX Live, latexmk, TikZ and listings installed.

```sh
latexmk -pdf -halt-on-error -outdir=build book.tex
```

Open `build/book.pdf`. The book uses source listings and checked text examples, so rebuilding the PDF does not require compiling LLVM.

## Clone and build LLVM with MLIR

The local labs use a single LLVM build for Clang, LLVM, MLIR and their C++ libraries. For background see [Getting started with MLIR](https://mlir.llvm.org/getting_started/), [LLVM build prerequisites](https://llvm.org/docs/GettingStarted.html) and the [LLVM CMake options](https://llvm.org/docs/CMake.html).

### 1. Prepare a Linux development machine

This configuration uses Ninja, LLD, ccache, libffi and Doxygen. On Ubuntu, a starting set of packages is

```sh
sudo apt-get update
sudo apt-get install build-essential git cmake ninja-build python3 ccache lld \
  libffi-dev doxygen graphviz zlib1g-dev libzstd-dev libxml2-dev
```

Allow substantial free space. The measured x86-64 RelWithDebInfo build directory used about **253 GiB**, excluding the checkout and compiler cache. Reduce the build jobs and parallel link jobs on a machine with less RAM.

### 2. Clone the source

Skip this step if you already have the checkout. The local source came from [HPSSA-LLVM/llvm-project](https://github.com/HPSSA-LLVM/llvm-project). The same [tested revision](https://github.com/llvm/llvm-project/commit/c1568852c9bb4fb6744014b44573f4f30892bf0a) is available in upstream LLVM. For a fresh checkout use

```sh
git clone https://github.com/llvm/llvm-project.git "$HOME/llvm-project"
git -C "$HOME/llvm-project" checkout --detach c1568852c9bb4fb6744014b44573f4f30892bf0a
```

Omit the checkout line to follow the default branch. LLVM APIs can change between revisions, so keep the headers, generated files, tools and libraries together.

### 3. Configure and build

These settings match the local CMake cache. The source directory ends in `/llvm`. The separate build directory holds generated headers, libraries and tools.

```sh
mkdir -p "$HOME/llvm_build"
cmake -G Ninja \
  -DLLVM_ENABLE_PROJECTS="llvm;mlir;clang;clang-tools-extra" \
  -DCMAKE_INSTALL_PREFIX=/usr \
  -DCMAKE_BUILD_TYPE=RelWithDebInfo \
  -DLLVM_ENABLE_ASSERTIONS=ON \
  -DLLVM_CCACHE_BUILD=ON \
  -DLLVM_BUILD_TESTS=ON \
  -DLLVM_INSTALL_UTILS=ON \
  -DLLVM_ENABLE_FFI=ON \
  -DLLVM_ENABLE_RTTI=ON \
  -DLLVM_TARGETS_TO_BUILD=host \
  -DLLVM_OPTIMIZED_TABLEGEN=ON \
  -DLLVM_PARALLEL_LINK_JOBS=2 \
  -DLLVM_ENABLE_DOXYGEN=ON \
  -DLLVM_USE_LINKER=lld \
  -DLLVM_ENABLE_RUNTIMES="compiler-rt;libc;libunwind" \
  -B "$HOME/llvm_build" -S "$HOME/llvm-project/llvm"

cmake --build "$HOME/llvm_build" -j 10
```

The host target limits native code generation to the build machine's architecture. Assertions help diagnose compiler bugs. The two-job link limit controls memory pressure during linking. The labs use the build tree directly. No installation into `/usr` is needed.

### 4. Export the tools

Run this block in your current shell. To persist it for new Zsh sessions, place the block once in `~/.zshenv`. For interactive Bash use `~/.bashrc`.

```sh
export LLVM_BUILD="$HOME/llvm_build"
export MLIR_INCLUDE="$HOME/llvm-project/mlir/include"
case ":$PATH:" in
  *":$LLVM_BUILD/bin:"*) ;;
  *) export PATH="$LLVM_BUILD/bin:$PATH" ;;
esac
```

### 5. Check the tools and compile an example

From the root of this learning repository, check the resolved paths and versions. The tested build reports `24.0.0git`. The first command should list tools from the same build directory.

```sh
which clang llvm-config opt lli mlir-opt mlir-translate mlir-tblgen
llvm-config --version
mlir-opt --version
mlir-translate --version

mkdir -p build
mlir-opt labs/f.mlir --convert-to-llvm -o build/quick.mlir
mlir-translate --mlir-to-llvmir build/quick.mlir -o build/quick.ll
opt -passes=verify -disable-output build/quick.ll
clang labs/main.c build/quick.ll -o build/quick
./build/quick
```

Expect 6, 7, 8 and 9 for inputs 0 through 3. The first tool lowers arithmetic and functions to the LLVM dialect. The second exports LLVM IR. The verifier checks structure, and Clang links the result with a C driver. Run `./labs/check.sh` and `./02-cmlir/run.sh` for the first two labs. Run `./03-kernels/run.sh` for native kernels. For a broader optional upstream test run, use `cmake --build "$LLVM_BUILD" --target check-mlir check-llvm -j 10`.

## Three labs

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

### Lab 3 · From MLIR to a native shared library

Start here to explore operations beyond the cMLIR grammar. Use a 64-bit Linux host with the standalone MLIR tools. No Python packages are required.

```sh
./03-kernels/run.sh
python3 03-kernels/demo.py
```

| Kernel | Construct | What to try |
| --- | --- | --- |
| [Euclidean GCD](03-kernels/gcd.mlir) | A data-dependent `scf.while` with two carried values | Trace (48, 18) until the divisor is zero. |
| [Second difference](03-kernels/stencil.mlir) | An affine loop, neighboring loads and a store | Change square numbers to a linear sequence. The interior becomes zero. |
| [Dot product](03-kernels/dot.mlir) | Four vector lanes, reduction and a scalar tail | Try lengths 3, 4 and 5 to see when each loop runs. |
| [Matrix product](03-kernels/matmul.mlir) | Dynamic shapes and `linalg.matmul` | Start the output at seven to see how accumulation works. |

Edit [demo.py](03-kernels/demo.py) to try different inputs. Rerun the build after editing MLIR. The [test harness](03-kernels/kernels.py) checks 99 cases against Python calculations. It uses contiguous row-major buffers and the 64-bit MLIR C interface. Keep inputs and outputs separate and supply matching dimensions.

Follow [run.sh](03-kernels/run.sh) through `03-kernels/out/matmul/`. Compare `loops.mlir`, `cfg.mlir`, `low.mlir` and `kernel.ll`. The first contains three nested loops obtained from one matrix operation. The resulting `kernel.so` is loaded by Python. The final two chapters of the book explain this pipeline and how to read the memory descriptors.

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

Run `./labs/check.sh` for Tiny, TableGen, the LLVM rewrite and the branch lab. Run Labs 2 and 3 separately. Keep PDFs, build products and native binaries under the ignored build and out directories. The small checked-in .ll and .mlir examples are readable text.

## GitHub Actions

The [LLVM and MLIR workflow](.github/workflows/llvm.yml) runs on pushes, pull requests and manual dispatch. It uses Ubuntu 26.04 packages for LLVM 21 inside a container, checks both standalone MLIR tools, then runs all four labs. [Lab 4](04-kernel-cpp/README.md) uses CMake, Ninja and CTest to build and test the C++ drivers. CI compares their demo output with Lab 3’s Python output and reports both checks in the job summary. A failure in any required tool, compiler, verifier or result comparison fails the job. No job commits build products.

The scripts default to your local build. Set `LLVM_BUILD` to a different matching prefix and `MLIR_INCLUDE` to the directory containing the mlir and mlir-c headers if using installed libraries. Start with a fresh out directory when switching toolchains.

### Reading the test and debug logs

Each lab prints a stage label, elapsed seconds and the file being built. A failed command reports its script, line number and exit code. The dominance failure in Lab 1 and the type error in Lab 2 are intentional negative tests. Look for the following success message before deciding whether the test failed.

For the same command traces and expected-versus-actual comparisons used in GitHub Actions, run from the repository root.

```sh
mkdir -p build
export LAB_DEBUG=1
./labs/check.sh > build/lab1.log 2>&1
./02-cmlir/run.sh > build/lab2.log 2>&1
./03-kernels/run.sh > build/lab3.log 2>&1
grep -F '[kernel]' build/lab3.log | head
unset LAB_DEBUG
```

Omit the redirection for live output. In GitHub Actions, open the lab step for the full trace or the job summary for status and generated IR counts. The workflow also runs the four sample calculations at the end. Debug messages go to standard error in the shell scripts so generated IR stays readable.
