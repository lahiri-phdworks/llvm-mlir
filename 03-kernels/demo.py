"""Edit the lists below and rerun this file after ./03-kernels/run.sh."""
from kernels import Vector, Matrix, gcd, stencil, dot, multiply

print('gcd(48, 18) =', gcd(48, 18))

samples = [1, 4, 9, 16, 25]
n = len(samples)
result = Vector((n,), [0] * n)
stencil(Vector((n,), samples), result)
print('second differences =', list(result.data))

x = [1, 2, 3, 4, 5, 6]
y = [2, 2, 2, 2, 2, 2]
if len(x) != len(y):
    raise ValueError('dot product needs equal lengths')
print('dot product =', dot(Vector((len(x),), x), Vector((len(y),), y)))

a = Matrix((2, 3), [1, 2, 3, 4, 5, 6])
b = Matrix((3, 2), [7, 8, 9, 10, 11, 12])
out = Matrix((2, 2), [0] * 4)
multiply(a, b, out)
print('matrix product =', list(out.data[:2]), list(out.data[2:]))
