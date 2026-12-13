cmake_minimum_required(VERSION 3.20)
project(KernelCpp LANGUAGES CXX)
enable_testing()
set(LLVM_BUILD "$ENV{HOME}/llvm_build" CACHE PATH "LLVM build or installation")
set(MLIR_INCLUDE "$ENV{HOME}/llvm-project/mlir/include" CACHE PATH "MLIR headers")
set(tools "${LLVM_BUILD}/bin")
set(objects)
foreach(name gcd stencil dot matmul)
  set(dir "${CMAKE_CURRENT_BINARY_DIR}/${name}")
  set(src "${CMAKE_CURRENT_SOURCE_DIR}/${name}.mlir")
  add_custom_command(
    OUTPUT "${dir}/kernel.o"
    BYPRODUCTS "${dir}/loops.mlir" "${dir}/cfg.mlir" "${dir}/low.mlir" "${dir}/kernel.ll"
    COMMAND "${CMAKE_COMMAND}" -E make_directory "${dir}"
    COMMAND "${tools}/mlir-opt" "${src}" --convert-linalg-to-loops --lower-affine -o "${dir}/loops.mlir"
    COMMAND "${tools}/mlir-opt" "${dir}/loops.mlir" --convert-scf-to-cf -o "${dir}/cfg.mlir"
    COMMAND "${tools}/mlir-opt" "${dir}/cfg.mlir" --convert-vector-to-llvm
            --finalize-memref-to-llvm --convert-to-llvm --reconcile-unrealized-casts -o "${dir}/low.mlir"
    COMMAND "${tools}/mlir-translate" --mlir-to-llvmir "${dir}/low.mlir" -o "${dir}/kernel.ll"
    COMMAND "${tools}/opt" -passes=verify -disable-output "${dir}/kernel.ll"
    COMMAND "${tools}/clang" -Wno-override-module -O2 -fPIC -c "${dir}/kernel.ll" -o "${dir}/kernel.o"
    DEPENDS "${src}" "${tools}/mlir-opt" "${tools}/mlir-translate" "${tools}/opt" "${tools}/clang"
    COMMENT "[${name}] Lower MLIR, verify LLVM IR and compile kernel.o"
    VERBATIM)
  list(APPEND objects "${dir}/kernel.o")
endforeach()

add_library(kernels STATIC ${objects})
set_target_properties(kernels PROPERTIES LINKER_LANGUAGE CXX)
target_include_directories(kernels SYSTEM PUBLIC "${MLIR_INCLUDE}")
target_compile_features(kernels PUBLIC cxx_std_17)
foreach(app driver tests)
  add_executable(${app} ${app}.cpp)
  target_link_libraries(${app} PRIVATE kernels)
  target_compile_options(${app} PRIVATE -Wall -Wextra -Wpedantic)
endforeach()
add_test(NAME native-kernels COMMAND tests)
