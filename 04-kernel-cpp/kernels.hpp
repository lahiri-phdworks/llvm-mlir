#pragma once
#include "mlir/ExecutionEngine/CRunnerUtils.h"
#include <cstdint>
#include <stdexcept>
#include <vector>

namespace lab {
using Buffer = std::vector<int32_t>;
using Vector = StridedMemRefType<int32_t, 1>;
using Matrix = StridedMemRefType<int32_t, 2>;
static_assert(sizeof(void *) == 8, "This lab uses a 64-bit host ABI");

// Scalar parameters are passed directly. MLIR's generated C wrappers take
// pointers to descriptors for the ranked memrefs.
extern "C" {
uint32_t gcd(uint32_t a, uint32_t b);
int32_t _mlir_ciface_dot(Vector *a, Vector *b);
void _mlir_ciface_stencil(Vector *a, Vector *out);
void _mlir_ciface_matmul(Matrix *a, Matrix *b, Matrix *out);
}

// Descriptors borrow the vector storage. Keep it alive and do not resize it
// while a descriptor is in use.
inline Vector view(Buffer &v) { return {v.data(), v.data(), 0, {static_cast<int64_t>(v.size())}, {1}}; }

inline Matrix matrix(Buffer &v, int64_t rows, int64_t cols) {
    if (rows < 0 || cols < 0 || (rows && cols > INT64_MAX / rows) || static_cast<size_t>(rows * cols) != v.size())
        throw std::invalid_argument("matrix shape does not match storage");
    return {v.data(), v.data(), 0, {rows, cols}, {cols, 1}};
}

inline int32_t dot(Buffer &x, Buffer &y) {
    if (x.size() != y.size())
        throw std::invalid_argument("dot requires equal lengths");
    auto a = view(x), b = view(y);
    return _mlir_ciface_dot(&a, &b);
}

inline void stencil(Buffer &input, Buffer &output) {
    if (&input == &output || input.size() != output.size())
        throw std::invalid_argument("stencil requires separate equal-sized buffers");
    auto a = view(input), result = view(output);
    _mlir_ciface_stencil(&a, &result);
}

inline void multiply(Matrix a, Matrix b, Matrix out) {
    if (a.sizes[1] != b.sizes[0] || out.sizes[0] != a.sizes[0] || out.sizes[1] != b.sizes[1])
        throw std::invalid_argument("incompatible matrix dimensions");
    if (out.data && (out.data == a.data || out.data == b.data))
        throw std::invalid_argument("matrix output must be separate");
    _mlir_ciface_matmul(&a, &b, &out);
}
} // namespace lab
