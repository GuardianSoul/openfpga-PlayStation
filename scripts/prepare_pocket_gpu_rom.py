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

    def offset(x, y, dx, delta):
        seq('LD ' + x, 'SUB ' + y, 'ST ' + dx, delta)

    def screen():
        # The two UV axes are checked exactly in the streaming front end.
        for uv, i in [('u', 'LOW'), ('v', 'HIGH')]:
            for j in [0, 3, 1, 2]:
                seq(i + ' t' + str(j), 'ST tmp')
                if j == 0:
                    save(uv)
                else:
                    seq('SUB ' + uv, 'ST tmp')
                    if j == 3:
                        seq('ABS tmp', 'UVOK')
                    else:
                        save(uv + str(j))
        for j in range(4):
            seq(f'LX p{j}', f'ST x{j}', f'LY p{j}', f'ST y{j}')
        # Pair vectors a=P1-P0, b=P2-P0, e=P3-P1, f=P3-P2.
        for n, i, j in [('a', 1, 0), ('b', 2, 0), ('e', 3, 1), ('f', 3, 2), ('g', 3, 0), ('h', 2, 1)]:
            for dim in 'xy':
                offset(dim + str(i), dim + str(j), dim + n, dim.upper() + 'OK')
        # Positive homogeneous camera depth is proportional to the opposite minor.
        for n, i, j in [('3', 'a', 'b'), ('1', 'f', 'b'), ('2', 'a', 'e'), ('0', 'f', 'e')]:
            mul('x' + j, 'y' + i)
            save('tmp')
            mul('x' + i, 'y' + j)
            seq('SUB tmp', 'ST tmp')
            if n == '3':
                emit('SIGN')
            seq('ORIENT tmp', 'AREA', 'ST z' + n)
            if n == '3':
                seq('ST min', 'ST max')
            else:
                seq('MIN min', 'ST min', 'LD z' + n, 'MAX max', 'ST max')
        seq(
            'LD min',
            'DOUBLE',
            'GE max',
            'DOUBLE',
            'ADD min',
            'ST tmp',
            'LD max',
            'DOUBLE',
            'DOUBLE',
            'GE tmp',
            'LD min',
            'DOUBLE',
            'DOUBLE',
            'DOUBLE',
            'ST bound',
        )
        for n in 'abefgh':
            mul('x' + n, 'x' + n)
            save('tmp')
            mul('y' + n, 'y' + n)
            seq('ADD tmp', 'ST length', 'LD bound', 'GE length')

    def planes():
        # Ri=sign(det012)*floor(2^28/zi), i=0,1,2. Use a common
        # surface for both triangles including the second triangle's far corner.
        for n in '012':
            seq('RECIP z' + n, 'LDQ', 'ST tmp')
            if n == '0':
                mul('z3', 'tmp', 20, False)
                scaled('d0')
            seq('ORIENT tmp', 'ST w' + n)
            if n != '0':
                seq('SUB w0', 'ST k' + n)
        # At P0 the denominator is D0. Cross(P-P0,b) and cross(a,P-P0)
        # give integer affine barycentric numerators, zero at the origin.
        for axis, other, i, j in [('x', 'y', 'b', 'a'), ('y', 'x', 'a', 'b')]:

            def axis_index(r):
                return '1' if r == 'b' else '2'

            mul(other + j, 'k' + axis_index(j))
            save('tmp')
            mul(other + i, 'k' + axis_index(i))
            emit('SUB', 'tmp')
            scaled('d' + axis)
            mul(other + i, 'w' + axis_index(i))
            save('s' + axis + axis_index(i))
            # Store in dedicated registers. Do not overwrite the input positions.
            mul(other + j, 'w' + axis_index(j))
            seq('ST tmp', 'NEG tmp')
            save('s' + axis + axis_index(j))
        for uv in ['u', 'v']:
            for axis in '0xy':
                if axis != '0':
                    mul(uv + '1', 's' + axis + '1', 9)
                    save('tmp')
                    mul(uv + '2', 's' + axis + '2', 9)
                    emit('ADD', 'tmp')
                    scaled('frac')
                # Store (u+0.5)*D and (v+0.5)*D to implement nearest sampling.
                mul(uv, 'd' + axis, 8, False)
                save('tmp')
                seq('LD d' + axis, 'SHR d0 1', 'ADD tmp')
                if axis != '0':
                    emit('ADD', 'frac')
                save(uv + axis)
        for c, n in enumerate('duv'):
            # Absolute screen-coordinate intercept. All wrapping is modulo 2^32.
            mul('x0', n + 'x')
            save('tmp')
            mul('y0', n + 'y')
            seq('ADD tmp', 'ST tmp', 'LD ' + n + '0', 'SUB tmp')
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
    rom = '\n'.join(
        f"        code[{i}] = 16'h{word:04x}; // {desc}" for i, (word, desc) in enumerate(prog)
    )

    if template.count('/*OPCODES*/') != 1 or template.count('/*ROM*/') != 1:
        raise ValueError('Unexpected projective mapper template')
    return template.replace('/*OPCODES*/', opcodes).replace('/*ROM*/', rom)
