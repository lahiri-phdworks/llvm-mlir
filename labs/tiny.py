"""Compile a one-variable expression to LLVM IR or MLIR."""
import sys

def lex(source, punctuation=''):
    i = 0
    while i < len(source):
        start = i
        c = source[i]
        i += 1
        if c.isspace():
            continue
        if c == '#':
            while i < len(source) and source[i] != '\n':
                i += 1
            continue
        if '0' <= c <= '9':
            kind = 'int'
            while i < len(source) and '0' <= source[i] <= '9':
                i += 1
        elif c.isalpha() or c == '_':
            kind = 'name'
            while i < len(source) and (source[i].isalnum() or source[i] == '_'):
                i += 1
        elif c in '+-*()' + punctuation:
            kind = c
        else:
            raise ValueError(f'unexpected {c!r} at {start}')
        yield kind, source[start:i], start
    yield 'end', '', i

class Parser:
    power = {'+': 10, '-': 10, '*': 20}

    def __init__(self, tokens):
        self.tokens = iter(tokens)
        self.current = next(self.tokens)

    def take(self):
        old = self.current
        self.current = next(self.tokens)
        return old

    def expr(self, minimum=0):
        kind, spelling, pos = self.current
        if kind in ('int', 'name'):
            left = self.take()
        elif kind == '(':
            self.take()
            left = self.expr()
            if self.current[0] != ')':
                raise ValueError(f'expected ) at {self.current[2]}')
            self.take()
        elif kind == '-':
            self.take()
            left = ('-', ('int', '0', pos), self.expr(30))
        else:
            raise ValueError(f'expected expression at {pos}')
        while self.power.get(self.current[0], -1) >= minimum:
            op = self.take()[0]
            right = self.expr(self.power[op] + 1)
            left = (op, left, right)
        return left

    def parse(self):
        tree = self.expr()
        if self.current[0] != 'end':
            raise ValueError(f'trailing token at {self.current[2]}')
        return tree

def check(node):
    tag, a, b = node
    if tag == 'name':
        if a != 'x':
            raise ValueError(f'unknown name {a} at {b}')
    elif tag == 'int':
        if int(a) >= 2**32:
            raise ValueError(f'literal too large at {b}')
    else:
        check(a)
        check(b)

def emit(tree, mlir=False):
    lines = []

    def visit(node):
        tag, a, b = node
        if tag == 'name':
            return '%x'
        if tag == 'int':
            number = int(a)
            if number >= 2**31:
                number -= 2**32
            if not mlir:
                return str(number)
            rhs = f'arith.constant {number} : i32'
        else:
            lhs, rhs = visit(a), visit(b)
            op = {'+': 'add', '-': 'sub', '*': 'mul'}[tag]
            if mlir:
                rhs = f'arith.{op}i {lhs}, {rhs} : i32'
            else:
                rhs = f'{op} i32 {lhs}, {rhs}'
        name = f'%v{len(lines)}'
        lines.append(f'  {name} = {rhs}')
        return name

    result = visit(tree)
    if mlir:
        header = 'func.func @f(%x: i32) -> i32 {'
        ret = f'  func.return {result} : i32'
    else:
        header = 'define i32 @f(i32 %x) {'
        ret = f'  ret i32 {result}'
    return '\n'.join([header, *lines, ret, '}'])

if __name__ == '__main__':
    if len(sys.argv) != 3 or sys.argv[1] not in ('tokens', 'ast', 'llvm', 'mlir'):
        sys.exit('usage: tiny.py tokens|ast|llvm|mlir "expression"')
    mode, source = sys.argv[1:]
    try:
        tokens = list(lex(source))
        if mode == 'tokens':
            print(*tokens, sep='\n')
        else:
            tree = Parser(tokens).parse()
            if mode == 'ast':
                print(tree)
            else:
                check(tree)
                print(emit(tree, mode == 'mlir'))
    except ValueError as error:
        sys.exit(str(error))
