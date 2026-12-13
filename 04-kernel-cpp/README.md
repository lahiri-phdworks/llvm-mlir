# Lab 4 · Call MLIR kernels from C++

The four MLIR inputs match [Lab 3](../03-kernels). Here CMake builds native object files and links them into two C++17 executables. Lab 3 keeps its Python implementation. Lab 4 runs independently of Python.

From the repository root on 64-bit Linux with CMake, Ninja and the existing LLVM/MLIR build, run

```sh
./04-kernel-cpp/run.sh
./04-kernel-cpp/out/driver
LAB_DEBUG=1 ./04-kernel-cpp/run.sh
```

The first command builds, tests and runs the demo. The second reruns just the demo. The third shows compiler commands and expected versus actual values. The script honors LLVM_BUILD and MLIR_INCLUDE and defaults to ~/llvm_build and ~/llvm-project/mlir/include.

## Follow one call

1. Read [driver.cpp](driver.cpp). The dot product uses six integers, so one group of four runs through the vector loop and two elements go through the scalar loop.
2. In [kernels.hpp](kernels.hpp), follow `lab::dot` into `view`. A vector owns the integers. Its descriptor borrows their address, records an offset of zero, the length and a unit stride. Keep the storage alive and stable while the descriptor is used.
3. Open `out/dot/kernel.ll` and find `_mlir_ciface_dot`. This generated C wrapper accepts two descriptor pointers. The C++ declaration uses C linkage so the linker sees the same symbol. GCD only takes integers, so it needs no descriptors.
4. Read [CMakeLists.txt](CMakeLists.txt) to see how the build turns each MLIR file into loops, blocks, LLVM dialect, LLVM IR and a native object. The archive `out/libkernels.a` contains the four objects.
5. Read [tests.cpp](tests.cpp). It checks 25 GCD pairs, 34 lengths each for dot and stencil, six matrix shapes and four invalid inputs. The C++ random generator uses different samples from Python. The four demo results match exactly.

Try changing the initial matrix output in driver.cpp from zero to seven. Rebuild and predict the result. Each entry increases by seven because the matrix operation accumulates into its destination.
