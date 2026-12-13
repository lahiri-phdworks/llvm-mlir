"""Call the native kernels using the 64-bit Linux MLIR memref ABI."""
import ctypes as c
import math
import os
from pathlib import Path
from random import Random

I, U, Index = c.c_int32, c.c_uint32, c.c_int64
root = Path(__file__).resolve().parent / 'out'


def descriptor(rank):
    class MemRef(c.Structure):
        _fields_ = [('allocated', c.POINTER(I)), ('aligned', c.POINTER(I)),
                    ('offset', Index), ('sizes', Index * rank),
                    ('strides', Index * rank)]

        def __init__(self, shape, values):
            if len(shape) != rank or len(values) != math.prod(shape):
                raise ValueError('buffer size disagrees with shape')
            data = (I * len(values))(*values)
            strides = [math.prod(shape[i+1:]) for i in range(rank)]
            super().__init__(data, data, 0, tuple(shape), tuple(strides))
            self.data = data  # keep storage alive until the call returns
    return MemRef


Vector, Matrix = descriptor(1), descriptor(2)


def kernel(name, result, *args):
    lib = c.CDLL(str(root / name / 'kernel.so'))
    fn = getattr(lib, name if name == 'gcd' else '_mlir_ciface_' + name)
    fn.argtypes, fn.restype = args, result
    return fn


gcd = kernel('gcd', U, U, U)
stencil = kernel('stencil', None, c.POINTER(Vector), c.POINTER(Vector))
dot = kernel('dot', I, c.POINTER(Vector), c.POINTER(Vector))
matmul = kernel('matmul', None, *([c.POINTER(Matrix)] * 3))


def check(label, got, expected):
    if os.getenv("LAB_DEBUG") == "1":
        print(f"[kernel] {label} expected={expected} actual={got}")
    if got != expected:
        raise AssertionError(f'{label}: got {got}, expected {expected}')


def multiply(a, b, out):
    m, k = a.sizes
    if b.sizes[0] != k or tuple(out.sizes) != (m, b.sizes[1]):
        raise ValueError('incompatible matrix dimensions')
    matmul(a, b, out)


def run():
    rng = Random(42)
    for a in [0, 1, 48, 97, 2**32-1]:
        for b in [0, 1, 18, 89, 2**31]:
            check(("gcd", a, b), gcd(a, b), math.gcd(a, b))
    print('gcd: 25 pairs passed')

    for n in range(34):
        x = [rng.randint(-100000, 100000) for _ in range(n)]
        y = [rng.randint(-100000, 100000) for _ in range(n)]
        a, b = Vector((n,), x), Vector((n,), y)
        expected = sum(u*v for u, v in zip(x, y))
        check(('dot', n), dot(a, b), I(expected).value)
        edges = [-777] * n
        out = Vector((n,), edges)
        stencil(a, out)
        for i in range(1, n-1):
            edges[i] = x[i-1] - 2*x[i] + x[i+1]
        check(('stencil', n), list(out.data), edges)
    print('dot and stencil: 34 lengths each passed')

    for m, k, n in [(2, 3, 2), (1, 1, 1), (3, 5, 4), (2, 0, 3), (0, 2, 3), (3, 2, 0)]:
        a = Matrix((m, k), [rng.randrange(-8, 9) for _ in range(m*k)])
        b = Matrix((k, n), [rng.randrange(-8, 9) for _ in range(k*n)])
        out = Matrix((m, n), [7] * (m*n))
        multiply(a, b, out)
        expected = [7 + sum(a.data[i*k+t]*b.data[t*n+j] for t in range(k))
                    for i in range(m) for j in range(n)]
        check(("matmul", m, k, n), list(out.data), expected)
    print('matmul: 6 shapes passed, including empty dimensions')


if __name__ == '__main__':
    run()
