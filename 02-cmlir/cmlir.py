"""A small C-like front end. Expressions reuse the book's Tiny parser."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'labs'))
from tiny import Parser, lex


class Frontend(Parser):
    def expect(self, spelling):
        if self.current[1] != spelling:
            raise ValueError(f'expected {spelling!r} at {self.current[2]}')
        self.take()

    def identifier(self):
        kind, name, pos = self.current
        if kind != 'name' or name in ('int', 'for', 'if', 'else', 'return'):
            raise ValueError(f'expected identifier at {pos}')
        self.take()
        return name

    def statement_expr(self):
        value = self.expr()
        self.expect(';')
        return value

    def loop(self):
        for token in 'for ( int'.split():
            self.expect(token)
        index = self.identifier()
        for token in ['=', '0', ';', index, '<']:
            self.expect(token)
        bound = self.identifier()
        for token in [';', index, '=', index, '+', '1', ')', '{']:
            self.expect(token)
        acc = self.identifier()
        self.expect('=')
        update = self.statement_expr()
        self.expect('}')
        return ('loop', index, bound, acc, update)

    def program(self):
        for token in 'int f ( int x ) {'.split():
            self.expect(token)
        statements = []
        while self.current[1] in ('int', 'for'):
            if self.current[1] == 'for':
                statements.append(self.loop())
            else:
                self.take()
                name = self.identifier()
                self.expect('=')
                statements.append(('let', name, self.statement_expr()))
        if self.current[1] == 'if':
            self.take()
            self.expect('(')
            lhs = self.expr()
            self.expect('<')
            rhs = self.expr()
            self.expect(')')
            self.expect('return')
            yes = self.statement_expr()
            self.expect('else')
            self.expect('return')
            result = ('if', lhs, rhs, yes, self.statement_expr())
        else:
            self.expect('return')
            result = ('return', self.statement_expr())
        self.expect('}')
        if self.current[0] != 'end':
            raise ValueError(f'trailing token at {self.current[2]}')
        return statements, result


class Emitter:
    def __init__(self):
        self.env = {'x': '%x'}
        self.lines = ['module {', '  func.func @f(%x: i32) -> i32 {']
        self.indent = 4
        self.counter = 0

    def line(self, text):
        self.lines.append(' ' * self.indent + text)

    def fresh(self):
        self.counter += 1
        return f'%v{self.counter}'

    def op(self, text):
        value = self.fresh()
        self.line(f'{value} = {text}')
        return value

    def lookup(self, name):
        if name not in self.env:
            raise ValueError(f'unknown variable {name}')
        return self.env[name]

    def expr(self, tree):
        tag, a, b = tree
        if tag == 'name':
            return self.lookup(a)
        if tag == 'int':
            if int(a) > 2147483647:
                raise ValueError(f'literal too large at {b}')
            return self.op(f'arith.constant {int(a)} : i32')
        left, right = self.expr(a), self.expr(b)
        opcode = {'+': 'addi', '-': 'subi', '*': 'muli'}[tag]
        return self.op(f'arith.{opcode} {left}, {right} : i32')

    def branch(self, lhs, rhs, yes, no):
        a, b = self.expr(lhs), self.expr(rhs)
        cond = self.op(f'arith.cmpi slt, {a}, {b} : i32')
        result = self.op(f'scf.if {cond} -> (i32) {{')
        for n, arm in enumerate((yes, no)):
            self.indent += 2
            value = self.expr(arm)
            self.line(f'scf.yield {value} : i32')
            self.indent -= 2
            if n == 0:
                self.line('} else {')
        self.line('}')
        return result

    def loop(self, index, bound, acc, update):
        if index in self.env or acc == 'x' or bound == acc:
            raise ValueError('loop needs a fresh index and a distinct local accumulator')
        limit, initial = self.lookup(bound), self.lookup(acc)
        zero = self.op('arith.constant 0 : i32')
        one = self.op('arith.constant 1 : i32')
        iv, carried = self.fresh(), self.fresh()
        result = self.op(f'scf.for {iv} = {zero} to {limit} step {one} '
                         f'iter_args({carried} = {initial}) -> (i32) : i32 {{')
        self.env[index], self.env[acc] = iv, carried
        self.indent += 2
        value = self.expr(update)
        self.line(f'scf.yield {value} : i32')
        self.indent -= 2
        self.line('}')
        del self.env[index]
        self.env[acc] = result

    def compile(self, statements, result):
        for tag, *args in statements:
            if tag == 'loop':
                self.loop(*args)
            else:
                name, tree = args
                if name in self.env:
                    raise ValueError(f'duplicate variable {name}')
                self.env[name] = self.expr(tree)
        value = self.branch(*result[1:]) if result[0] == 'if' else self.expr(result[1])
        self.line(f'func.return {value} : i32')
        return '\n'.join(self.lines + ['  }', '}'])


def compile_source(source):
    program = Frontend(lex(source, '{};=<')).program()
    return Emitter().compile(*program)


if __name__ == '__main__':
    if len(sys.argv) != 2:
        sys.exit('usage: cmlir.py file.cm')
    try:
        print(compile_source(Path(sys.argv[1]).read_text()))
    except (ValueError, OSError) as error:
        sys.exit(str(error))
