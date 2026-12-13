"""Compare native output with independent mathematical formulas."""
import os
import subprocess
from cmlir import compile_source

cases = {
    'scale': lambda x: 3*x + 2,
    'distance': lambda x: (x-4)**2,
    'absolute': abs,
    'squares': lambda x: x*(x-1)*(2*x-1)//6 if x > 0 else 0,
}

def signed(x):
    return (x + 2**31) % 2**32 - 2**31

for name, model in cases.items():
    inputs = [-2**31, -17, -1, 0, 1, 2, 4, 5, 17, 65537]
    if name != 'squares':
        inputs.append(2**31-1)
    data = ''.join(f'{x}\n' for x in inputs)
    run = subprocess.run([f'out/{name}/f'], input=data, text=True,
                         capture_output=True, timeout=10, check=True)
    got = list(map(int, run.stdout.splitlines()))
    expected = [signed(model(x)) for x in inputs]
    if os.getenv("LAB_DEBUG") == "1":
        for x, actual, want in zip(inputs, got, expected):
            print(f"[{name}] x={x} expected={want} actual={actual}")
    if got != expected:
        raise SystemExit(f'{name}: expected {expected}, got {got}')
    print(f'{name}: {len(inputs)} native results matched')

for body, diagnostic in [
    ('return missing;', 'unknown variable'),
    ('int x = 1; return x;', 'duplicate variable'),
    ('return x', 'expected'),
    ('if (x < 0) return 1;', 'expected'),
    ('return 2147483648;', 'literal too large'),
    ('int s=0; for(int i=0;i<x;i=i+1){s=s+i;} return i;', 'unknown variable'),
    ('int s=0; for(int i=0;i<s;i=i+1){s=s+i;} return s;', 'distinct local'),
]:
    try:
        compile_source('int f(int x){' + body + '}')
    except ValueError as error:
        print(f"[negative] {body} -> {error}")
        if diagnostic not in str(error):
            raise
    else:
        raise SystemExit(f'accepted invalid input: {body}')
print('7 invalid programs rejected')
