# SPDX-License-Identifier: GPL-2.0-only
"""Build the fixed setup program for large textured quads.

Each 16-bit word selects an operation, scratch address and argument.
Emit named operations with their encoding so reviewers can match the
program to the corresponding case in the generated RTL.
"""


def assemble(template):
    ops = 'LD ST LX LY LOW HIGH ADD SUB NEG ABS SIGN ORIENT GE MIN MAX XOK YOK UVOK AREA DOUBLE SHR MUL UMUL RECIP LDQ OUT ACCEPT'.split()
    reg = ['p0', 'p1', 'p2', 'p3', 't0', 't1', 't2', 't3']
    prog = []

    def emit(op, name='', param=0):
        if name and name not in reg:
            assert op == 'ST', (op, name)
            reg.append(name)
        a = reg.index(name) if name else 0
        assert a < 64 and 0 <= param < 32
        prog.append((ops.index(op) << 11 | a << 5 | param, f'{op} {name} {param or ""}'.strip()))

    def seq(*instructions):
        for ins in instructions:
            op, *rest = ins.split()
            emit(op, rest[0] if rest else '', int(rest[1]) if len(rest) > 1 else 0)

    def load(x):
        emit('LD', x)

    def save(x):
        emit('ST', x)

    def mul(a, b, bits=13, signed=True):
        load(a)
        emit('MUL' if signed else 'UMUL', b, bits - 1)

    def scaled(a):
        # Arithmetic division by 128, ties towards positive infinity.
        emit('SHR')
        save(a)

    def screen():
        # Reject on the two diagonal UV spans before decoding the other UVs.
        for uv, get in [('u', 'LOW'), ('v', 'HIGH')]:
            seq(get + ' t0', 'ST ' + uv, get + ' t3', 'SUB ' + uv, 'ST tmp', 'ABS tmp', 'UVOK')

        # a=P1-P0, b=P2-P0, g=P3-P0. Retain signed dx and dy only
        # after checking their 11-bit and 10-bit bounds, respectively.
        def delta(axis, k, n):
            seq(
                'L' + axis.upper() + ' p' + str(k),
                'SUB ' + axis + '0',
                axis.upper() + 'OK',
                'ST ' + axis + n,
            )

        for dim in 'xy':
            seq('L' + dim.upper() + ' p0', 'ST ' + dim + '0')
            delta(dim, 2, 'b')
            delta(dim, 1, 'a')

        def minor(i, j, n):
            # First factor is the already checked y_i in the accumulator.
            emit('MUL', 'x' + j, 9)
            save('tmp')
            mul('y' + j, 'x' + i, 10)
            seq('SUB tmp', 'ST tmp')
            if n == '3':
                emit('SIGN')
            seq('ORIENT tmp', 'AREA', 'ST z' + n)

        minor('a', 'b', '3')
        for dim in 'xy':
            delta(dim, 3, 'g')
        minor('g', 'b', '1')
        load('ya')
        minor('a', 'g', '2')
        # cross(g-b,g-a) = cross(g,b) + cross(a,g) - cross(a,b).
        seq('ADD z1', 'SUB z3', 'AREA', 'ST z0')
        seq(
            'MAX z1',
            'MAX z2',
            'MAX z3',
            'ST max',
            'LD z0',
            'MIN z1',
            'MIN z2',
            'MIN z3',
            'ST min',
            'DOUBLE',
            'GE max',
            'DOUBLE',
            'ST m4',
            'ADD min',
            'ST tmp',
            'LD max',
            'DOUBLE',
            'DOUBLE',
            'GE tmp',
            'LD m4',
            'DOUBLE',
            'ST bound',
        )

        # h is the other diagonal. Its y component is reversed so that
        # both denominator gradients can use ADD and SUB in the same order.
        def distance(n, dx='', dy='', update=False, check=True):
            for axis, pair, width in [('x', dx, 11), ('y', dy, 10)]:
                if pair:
                    seq(
                        'LD ' + axis + pair[0],
                        'SUB ' + axis + pair[1],
                        axis.upper() + 'OK',
                        'ST ' + axis + n,
                    )
                else:
                    load(axis + n)
                emit('MUL', axis + n, width - 1)
                if axis == 'x':
                    save('tmp')
            emit('ADD', 'tmp')
            if update:
                emit('MAX', 'length')
            save('length')
            if check:
                seq('LD bound', 'GE length')

        distance('h', 'ba', 'ab')
        distance('g')
        # The maximum of all four remaining squared lengths must fit the same bound.
        distance('a', check=False)
        distance('b', update=True, check=False)
        distance('e', 'ga', 'ga', update=True, check=False)
        distance('f', 'gb', 'gb', update=True)

    def planes():
        # 4096 <= z implies floor(2^28/z) <= 65536. The unsigned
        # reciprocal fits 17 bits, including the equality case.
        for n in '012':
            seq('RECIP z' + n, 'LDQ', 'ST tmp')
            if n == '0':
                emit('UMUL', 'z3', 16)
                scaled('d0')
                seq('SHR d0 1', 'ST half0')
            seq('ORIENT tmp', 'ST w' + n)

        # Share the unrounded products between the D and UV gradients.
        # Dx = by*w1 - ay*w2 + (ay-by)*w0
        # Dy = ax*w2 - bx*w1 + (bx-ax)*w0
        for axis, other, width, plus, minus in [('x', 'y', 10, '1', '2'), ('y', 'x', 11, '2', '1')]:
            mul(other + 'b', 'w1', width)
            save('s' + axis + '1')
            mul(other + 'a', 'w2', width)
            save('s' + axis + '2')
            mul(other + 'h', 'w0', width)
            seq('ADD s' + axis + plus, 'SUB s' + axis + minus)
            scaled('d' + axis)
            seq('SHR d0 1', 'ST half' + axis)
        for uv, get in [('u', 'LOW'), ('v', 'HIGH')]:
            for axis, plus, minus in [('x', '1', '2'), ('y', '2', '1')]:
                for j in [minus, plus]:
                    seq(get + ' t' + j, 'SUB ' + uv)
                    emit('MUL', 's' + axis + j, 8)
                    if j == minus:
                        save('tmp')
                emit('SUB', 'tmp')
                scaled('frac')
                mul(uv, 'd' + axis, 8, False)
                seq('ADD half' + axis, 'ADD frac', 'ST ' + uv + axis)

        for c, n in enumerate('duv'):
            # The translated origin is a signed 12-bit input. Products and
            # sums wrap at 32 bits just as they do in the original program.
            mul('x0', n + 'x', 12)
            save('tmp')
            mul('y0', n + 'y', 12)
            seq('ADD tmp', 'ST tmp')
            if c:
                mul(n, 'd0', 8, False)
                seq('SUB tmp', 'ADD half0')
            else:
                seq('LD d0', 'SUB tmp')
            emit('OUT', '', 4 * c)
            load(n + 'x')
            emit('OUT', '', 4 * c + 1)
            load(n + 'y')
            emit('OUT', '', 4 * c + 2)
            emit('ADD', n + 'x')
            emit('OUT', '', 4 * c + 3)
        emit('ACCEPT')

    screen()
    planes()
    # After the input positions have been unpacked, their addresses
    # are available for the denominator coefficients. OP_OUT can reuse
    # the ST write port by supplying its address in the instruction.
    used = set()
    for i, (word, desc) in enumerate(prog):
        op = ops[word >> 11]
        addr = (word >> 5) & 63
        if op == 'OUT' and (word & 31) < 4:
            a = word & 3
            assert addr == 0 and a not in used
            used.add(a)
            prog[i] = (word | (a << 5), desc + ' -> p' + str(a))
        elif used and op not in ('OUT', 'ACCEPT'):
            assert addr not in used, desc
    assert used == set(range(4))
    assert len(prog) <= 512 and len(ops) <= 32 and len(reg) <= 64, (len(prog), len(reg))
    opcodes = ',\n        '.join(f"OP_{op} = 5'd{i}" for i, op in enumerate(ops))
    rom = '\n'.join(f"        code[{i}] = 16'h{word:04x}; // {desc}" for i, (word, desc) in enumerate(prog))

    if template.count('/*OPCODES*/') != 1 or template.count('/*ROM*/') != 1:
        raise ValueError('Unexpected projective mapper template')
    return template.replace('/*OPCODES*/', opcodes).replace('/*ROM*/', rom)
