#!/usr/bin/env python3
"""Assembler for the cd_subcpu firmware (cd-rewrite-061; ISA in rtl/cd/cd_subcpu.vhd).

usage: cd_fw_asm.py SOURCE.s [--hex OUT.hex] [--vhdl OUT.vhd] [--depth 2048] [--list OUT.lst] [--dhex OUT.hex] [--drop-dead]

--drop-dead leaves out the jump that elif / else / endwhile / endloop add after a body ending in b or ret: no path reaches it,
and the second copy of any block that only jumps reach: only addresses change, no timing.

Syntax (one statement per line, ';' comments):
  label:                      .equ NAME expr        .word expr[, expr...]   (20-bit data words for ldt)
  .dmem ADDR, expr[, ...]     data RAM initial words at ADDR.. (0..127 and 144..255, 28 bits; --dhex writes all 128, or 256 when 144.. is used)
  add rA, rB, rC   sub/and/or/xor likewise          addi rA, rB, s7   andi/ori rA, rB, u7
  shl1/shr1/shl4/shr4 rA, rB  mov rA, rB (= addi rA, rB, 0)
  li rA, expr     (1..3 words: limm + lsh)          cmp rB, rC   cmpi rB, u7   btst rB, bit
  bset rA, rB, bit   bclr rA, rB, bit                b/beq/bne/blo/bhs/bmi/bpl/bhi/bls label
  call label   ret   in rA, port   out port, rB   ld rA, [rB+u7]   st [rB+u7], rA   ldt rA, [rB+u7]
  wait rA, rC
Structured control (expands to compare + branch):
  if COND / elif COND / else / endif      while COND / endwhile      loop / endloop / break
  COND:  rB == rC|imm   rB != ..   rB < ..   rB >= ..   rB > ..   rB <= ..   (unsigned; imm 0..127)
         bit rB, n      !bit rB, n
Expressions are Python integer expressions over .equ names.
"""
import argparse, re, sys

OPS = {'nop': 0, 'add': 1, 'sub': 2, 'and': 3, 'or': 4, 'xor': 5, 'addi': 6, 'andi': 7, 'ori': 8, 'shf': 9,
       'limm': 10, 'lsh': 11, 'cmp': 12, 'cmpi': 13, 'btst': 14, 'bset': 15, 'bclr': 16, 'br': 17, 'call': 18,
       'ret': 19, 'in': 20, 'out': 21, 'ld': 22, 'st': 23, 'ldt': 24, 'wait': 25}
COND = {'b': 0, 'beq': 1, 'bne': 2, 'blo': 3, 'bhs': 4, 'bmi': 5, 'bhi': 6, 'bls': 7}
SHF = {'shl1': 0, 'shr1': 1, 'shl4': 2, 'shr4': 3}
INV = {'beq': 'bne', 'bne': 'beq', 'blo': 'bhs', 'bhs': 'blo', 'bhi': 'bls', 'bls': 'bhi'}


class AsmError(Exception):
    pass


def reg(t):
    m = re.fullmatch(r'r(\d+)', t.strip())
    if not m or int(m.group(1)) > 15:
        raise AsmError(f'bad register {t!r}')
    return int(m.group(1))


def word(op, a=0, b=0, imm=0):
    return (op << 15) | (a << 11) | (b << 7) | (imm & 0x7F)


class Asm:
    def __init__(self):
        self.equ = {}
        self.labels = {}
        self.out = []          # (addr, kind, payload, line)
        self.uid = 0
        self.fwd = set()
        self.drop_dead = False
        self.merge_tails = False
        self.pack = False
        self.no_range = False   # the unpacked copy --pack is checked against may pass 4,096 words

    def ev(self, e, line):
        try:
            return int(eval(e, {'__builtins__': {}}, dict(self.equ)))
        except Exception as ex:
            raise AsmError(f'line {line}: cannot evaluate {e!r}: {ex}')

    def new(self, p):
        self.uid += 1
        return f'.{p}{self.uid}'

    # ---------------------------------------------------------------- pass 1: expand macros to primitive statements
    def expand(self, lines):
        prims = []
        stack = []

        def cond_branch(cond, target, line, negate):
            """branch to target when COND is false (negate=True) or true"""
            m = re.fullmatch(r'(!?)bit\s+(r\d+)\s*,\s*(.+)', cond)
            if m:
                prims.append((line, 'btst', [m.group(2), m.group(3)]))
                is_set_true = m.group(1) == ''
                # btst: Z=1 when the bit is clear
                br_when_true = 'bne' if is_set_true else 'beq'
                br = INV[br_when_true] if negate else br_when_true
                prims.append((line, br, [target]))
                return
            m = re.fullmatch(r'(r\d+)\s*(==|!=|<=|>=|<|>)\s*(.+)', cond)
            if not m:
                raise AsmError(f'line {line}: bad condition {cond!r}')
            x, op, y = m.groups()
            if re.fullmatch(r'r\d+', y.strip()):
                prims.append((line, 'cmp', [x, y.strip()]))
            else:
                prims.append((line, 'cmpi', [x, y.strip()]))
            br_true = {'==': 'beq', '!=': 'bne', '<': 'blo', '>=': 'bhs', '>': 'bhi', '<=': 'bls'}[op]
            prims.append((line, INV[br_true] if negate else br_true, [target]))

        for n, raw in enumerate(lines, 1):
            s = raw.split(';', 1)[0].strip()
            if not s:
                continue
            m = re.fullmatch(r'([A-Za-z_.][\w.]*):\s*(.*)', s)
            if m:
                prims.append((n, 'label', [m.group(1)]))
                s = m.group(2).strip()
                if not s:
                    continue
            parts = s.split(None, 1)
            mn, rest = parts[0].lower(), (parts[1] if len(parts) > 1 else '')
            if mn == 'if':
                f_else, f_end = self.new('else'), self.new('endif')
                stack.append(['if', f_else, f_end, False])
                cond_branch(rest.strip(), f_else, n, True)
            elif mn == 'elif':
                t = stack[-1]
                if t[0] != 'if' or t[3]: raise AsmError(f'line {n}: elif without if')
                prims.append((n, 'b', [t[2]]))
                prims.append((n, 'label', [t[1]]))
                t[1] = self.new('else')
                cond_branch(rest.strip(), t[1], n, True)
            elif mn == 'else':
                t = stack[-1]
                if t[0] != 'if' or t[3]: raise AsmError(f'line {n}: else without if')
                prims.append((n, 'b', [t[2]]))
                prims.append((n, 'label', [t[1]]))
                t[3] = True
            elif mn == 'endif':
                t = stack.pop()
                if t[0] != 'if': raise AsmError(f'line {n}: endif without if')
                if not t[3]:
                    prims.append((n, 'label', [t[1]]))
                prims.append((n, 'label', [t[2]]))
            elif mn == 'while':
                top, end = self.new('wtop'), self.new('wend')
                stack.append(['while', top, end])
                prims.append((n, 'label', [top]))
                cond_branch(rest.strip(), end, n, True)
            elif mn == 'endwhile':
                t = stack.pop()
                if t[0] != 'while': raise AsmError(f'line {n}: endwhile without while')
                prims.append((n, 'b', [t[1]]))
                prims.append((n, 'label', [t[2]]))
            elif mn == 'loop':
                top, end = self.new('ltop'), self.new('lend')
                stack.append(['loop', top, end])
                prims.append((n, 'label', [top]))
            elif mn == 'endloop':
                t = stack.pop()
                if t[0] != 'loop': raise AsmError(f'line {n}: endloop without loop')
                prims.append((n, 'b', [t[1]]))
                prims.append((n, 'label', [t[2]]))
            elif mn == 'break':
                t = next((x for x in reversed(stack) if x[0] in ('loop', 'while')), None)
                if t is None: raise AsmError(f'line {n}: break outside a loop')
                prims.append((n, 'b', [t[2]]))
            else:
                args = [a.strip() for a in re.split(r',(?![^\[]*\])', rest)] if rest else []
                prims.append((n, mn, args))
        if stack:
            raise AsmError(f'unclosed {stack[-1][0]}')
        return prims

    def size(self, mn, args, line):
        if mn in ('label', '.equ', '.dmem'):
            return 0
        if mn == '.word':
            return len(args)
        if mn == 'li':
            try:
                v = self.ev(args[1], line) & 0xFFFFFFFF
            except AsmError:
                if args[1].strip() in self.prev:   # forward label: size from the previous iteration
                    v = self.prev[args[1].strip()]
                else:
                    self.fwd.add(line)
                    return 1
            return 1 if v < 2048 else (2 if v < 2**22 else 3)
        return 1

    def assemble(self, text):
        self.prev = {}
        for it in range(6):
            self.equ, self.labels, self.fwd, self.uid = {}, {}, set(), 0
            try:
                words = self.assemble1(text)
                return words
            except AsmError as e:
                if 'forward label' not in str(e) or not self.labels:
                    raise
                if self.prev == self.labels:
                    raise
                self.prev = dict(self.labels)
        raise AsmError('label sizes do not converge')

    @staticmethod
    def share(prims):
        """A block that only jumps reach (it follows b / ret) and that ends in b / ret goes when the same statements stand elsewhere:
        its labels move there. The same instructions run, at other addresses."""
        ends = ('b', 'ret')
        while True:
            alias = {}                       # label -> first label of its address
            group = []
            for x in prims:
                if x[1] == 'label':
                    group.append(x[2][0])
                    alias[x[2][0]] = group[0]
                elif x[1] != '.equ':
                    group = []
            code = [(i, (x[1], tuple(alias.get(a, a) for a in x[2]))) for i, x in enumerate(prims) if x[1] not in ('label', '.equ')]
            seg, s = [], 0                   # cd-rom-page: blocks move only within their .org segment (a branch keeps its page)
            for _, c in code:
                s += c[0] == '.org'
                seg.append(s)
            seen = {}
            for k in range(len(code)):       # every suffix that ends in b / ret
                if code[k][1][0] in ends:
                    j = k
                    while j >= 0 and (j == k or code[j][1][0] not in ends) and code[j][1][0] not in ('.org', '.word', '.dmem') and k - j < 12:
                        seen.setdefault(tuple(c for _, c in code[j:k + 1]), []).append(j)
                        j -= 1
            best = None
            for k in range(1, len(code)):
                if code[k - 1][1][0] not in ends:
                    continue
                e = k
                while e < len(code) and code[e][1][0] not in ends:
                    e += 1
                if e == len(code):
                    continue
                at = [j for j in seen.get(tuple(c for _, c in code[k:e + 1]), []) if j != k and seg[j] == seg[k]]
                if at and (best is None or e - k > best[1] - best[0]):
                    best = (k, e, at[0])
            if best is None:
                return prims
            k, e, j = best
            first, last = code[k - 1][0] + 1, code[e][0]
            put = {}                         # each label keeps its place in the block
            n = 0
            for x in prims[first:last + 1]:
                if x[1] in ('label', '.equ'):
                    put.setdefault(code[j + n][0], []).append(x)
                else:
                    n += 1
            cut = []
            for i, x in enumerate(prims):
                cut += put.get(i, [])
                cut.append(None if first <= i <= last else x)
            prims = [x for x in cut if x is not None]

    @staticmethod
    def tails(prims):
        """--merge-tails: fewer words, the same instructions in the same order on every path, plus jumps. (1) call f; ret -> b f
        (no label on the ret). (2) a run ending in b / ret that also ends another run: the later copy becomes a jump to the
        earlier one; labels inside it move there. Each changed path runs one instruction more (2) or one less (1)."""
        n = 0
        while True:
            code = [i for i, x in enumerate(prims) if x[1] not in ('label', '.equ')]
            lab = {i for i, x in enumerate(prims) if x[1] == 'label'}
            done = False
            for a, b in zip(code, code[1:]):
                if prims[a][1] == 'call' and prims[b][1] == 'ret' and not any(i in lab for i in range(a + 1, b + 1)):
                    prims = prims[:a] + [(prims[a][0], 'b', prims[a][2])] + prims[a + 1:b] + prims[b + 1:]
                    done = True
                    break
            if done:
                continue
            key = {i: (prims[i][1], tuple(prims[i][2])) for i in code}
            ends = [k for k, i in enumerate(code) if key[i][0] in ('b', 'ret')]
            best = None
            for x in ends:
                for y in ends:
                    if y <= x:
                        continue
                    L = 0
                    while x - L >= 0 and code[y - L] != code[x] and key[code[x - L]] == key[code[y - L]] and \
                            (L == 0 or key[code[x - L]][0] not in ('b', 'ret')) and key[code[y - L]][0] not in ('.org', '.word', '.dmem') and y - L > x:
                        L += 1
                    if L >= 2 and (best is None or L > best[0]):
                        best = (L, x, y)
            if best is None:
                return prims
            L, x, y = best
            n += 1
            to = f'.mt{n}'
            k0 = code[x - L + 1]
            first, last = code[y - L + 1], code[y]
            put = {}
            m = 0
            for i in range(first, last + 1):
                if prims[i][1] in ('label', '.equ'):
                    put.setdefault(code[x - L + 1 + m], []).append(prims[i])
                else:
                    m += 1
            out = []
            for i, z in enumerate(prims):
                if i == k0:
                    out.append((z[0], 'label', [to]))
                out += put.get(i, [])
                if first <= i <= last:
                    if i == first:
                        out.append((z[0], 'b', [to]))
                    continue
                out.append(z)
            prims = out

    INTERNAL = ('nop', 'add', 'sub', 'and', 'or', 'xor', 'addi', 'andi', 'ori', 'shl1', 'shr1', 'shl4', 'shr4', 'mov', 'li',
                'cmp', 'cmpi', 'btst', 'bset', 'bclr', 'ld', 'ldt')
    FLAGS = ('add', 'sub', 'addi', 'mov', 'cmp', 'cmpi', 'btst')

    pack_stats = (0, 0, 0)

    @staticmethod
    def size_of(x):
        return len(x[2]) if x[1] == '.word' else (2 if x[1] == 'li' else 1)   # li: 1-3 words, counted 2 (report only)

    @staticmethod
    def pack_(prims):
        """--pack: fewer words, every path runs the same instructions in the same number of clocks, every IN / OUT / ST /
        WAIT on the same clock.  (1) Code no path reaches goes.  (2) An arm ending I1..Ik; b L where the k instructions
        just before L are I1..Ik (register / ALU / LD only): the arm becomes b to the first of them (the k instructions
        run after the jump instead of before it).  (3) Both successors of a conditional branch start with the same
        register instruction that sets no flag, and the taken one has no other way in: one copy goes before the branch."""
        self_stats = [0, 0, 0]
        def refs():
            r = {}
            for x in prims:
                if x[1] in ('label', '.equ'):
                    continue
                for a in x[2]:
                    for t in re.findall(r'[A-Za-z_.][\w.]*', a):
                        r[t] = r.get(t, 0) + 1
            return r
        # (1) reachability (roots: the first instruction and any label used other than as a branch / call target)
        lab = {x[2][0]: i for i, x in enumerate(prims) if x[1] == 'label'}
        code = [i for i, x in enumerate(prims) if x[1] not in ('label', '.equ', '.dmem', '.org', '.word')]
        nxt = {a: b for a, b in zip(code, code[1:])}
        def first_at(i):
            while i < len(prims) and prims[i][1] in ('label', '.equ', '.dmem', '.org'):
                i += 1
            return i
        roots = [code[0]]
        for x in prims:
            if x[1] in ('label', '.equ', '.dmem') or x[1] in COND or x[1] == 'call':
                continue
            for a in x[2]:
                roots += [first_at(lab[t]) for t in re.findall(r'[A-Za-z_.][\w.]*', a) if t in lab]
        seen, st = set(), roots
        while st:
            i = st.pop()
            if i in seen or i >= len(prims):
                continue
            seen.add(i)
            mn, args = prims[i][1], prims[i][2]
            if mn in COND or mn == 'call':
                st.append(first_at(lab[args[0]]))
            if mn not in ('b', 'ret') and i in nxt:
                st.append(nxt[i])
        self_stats[0] = sum(Asm.size_of(x) for i, x in enumerate(prims) if i not in seen and x[1] not in ('label', '.equ', '.dmem', '.word', '.org'))
        prims = [x for i, x in enumerate(prims) if i in seen or x[1] in ('label', '.equ', '.dmem', '.word', '.org')]
        n = 0
        while True:
            changed = False
            code = [i for i, x in enumerate(prims) if x[1] not in ('label', '.equ')]
            pos = {i: c for c, i in enumerate(code)}
            lab = {x[2][0]: i for i, x in enumerate(prims) if x[1] == 'label'}
            key = lambda c: (prims[code[c]][1], tuple(prims[code[c]][2]))
            labelled = lambda a, b: any(prims[j][1] == 'label' for j in range(a, b))   # a label in prims[a:b]
            segof = lambda j: sum(1 for x in prims[:j] if x[1] == '.org')                # cd-rom-page: .org segment of prims[j]
            # (2) retarget
            for c, i in enumerate(code):
                if prims[i][1] != 'b':
                    continue
                t = lab[prims[i][2][0]]
                ct = pos[first_at(t)]
                k = 0
                while c - k - 1 >= 0 and ct - k - 1 >= 0:
                    a, b = c - k - 1, ct - k - 1
                    if key(a) != key(b) or key(a)[0] not in Asm.INTERNAL or not (c < b or ct - 1 < a):
                        break                                       # the arm a..c and the run b..ct-1 stay apart
                    if labelled(code[a] + 1, code[c] + 1):          # no way into the arm after its first instruction
                        break
                    if any(prims[j][1] in ('.org', '.word', '.dmem') for j in range(code[b], code[ct - k])):
                        break
                    k += 1
                if k and segof(i) != segof(code[ct - k]):
                    k = 0
                if k:
                    n += 1
                    self_stats[1] += k
                    to = f'.pk{n}'
                    tgt = code[ct - k]
                    drop = set(code[c - k:c])
                    out = []
                    for j, x in enumerate(prims):
                        if j == tgt:
                            out.append((x[0], 'label', [to]))
                        if j in drop:
                            continue
                        out.append((x[0], 'b', [to]) if j == i else x)
                    prims = out
                    changed = True
                    break
            if changed:
                continue
            # (3) hoist
            r = refs()
            for c, i in enumerate(code[:-1]):
                mn = prims[i][1]
                if mn not in COND or mn == 'b' or labelled(i + 1, code[c + 1]):
                    continue
                t = lab[prims[i][2][0]]
                ct = pos[first_at(t)]
                if ct == c + 1 or key(c + 1) != key(ct) or key(ct)[0] not in Asm.INTERNAL or key(ct)[0] in Asm.FLAGS:
                    continue
                if prims[code[ct - 1]][1] not in ('b', 'ret'):
                    continue
                labs = [prims[j][2][0] for j in range(code[ct - 1] + 1, code[ct]) if prims[j][1] == 'label']
                if any(r.get(L, 0) != (L == prims[i][2][0]) for L in labs):
                    continue
                if any(prims[j][1] in ('.org', '.word', '.dmem') for j in range(code[ct - 1], code[ct])):
                    continue
                f, tt = code[c + 1], code[ct]
                self_stats[2] += 1
                out = []
                for j, x in enumerate(prims):
                    if j == i:
                        out.append(prims[f])
                    if j in (f, tt):
                        continue
                    out.append(x)
                prims = out
                changed = True
                break
            if not changed:
                Asm.pack_stats = tuple(self_stats)
                return prims

    def org(self, pc, args, line):
        """cd-rom-page: .org; the unpacked copy --pack is checked against may run past it (only its instructions count)"""
        v = self.ev(args[0], line)
        return pc if self.no_range and pc > v else v

    def assemble1(self, text):
        prims = self.expand(text.split('\n'))
        if self.drop_dead:
            prims = [x for i, x in enumerate(prims) if not (x[1] == 'b' and i and prims[i - 1][1] in ('b', 'ret'))]
        if self.drop_dead:
            prims = self.share(prims)
        if self.merge_tails:
            prims = self.tails(prims)
        if self.pack:
            prims = self.pack_(prims)
        last = None
        for line, mn, args in prims:     # cd-rom-page: no instruction runs on into an .org
            if mn == '.org' and last is not None and last not in ('b', 'ret'):
                raise AsmError(f'line {line}: .org after {last}: the code before it would run on into the gap')
            if mn not in ('label', '.equ', '.dmem', '.org'):
                last = mn
        self.prims = prims
        # .equ first (in order), labels by sizes
        pc = 0
        for line, mn, args in prims:
            if mn == '.equ':
                name, expr = args[0].split(None, 1) if len(args) == 1 else (args[0], args[1])
                self.equ[name] = self.ev(expr, line)
            elif mn == 'label':
                if args[0] in self.labels:
                    raise AsmError(f'line {line}: duplicate label {args[0]}')
                self.labels[args[0]] = pc
                self.equ[args[0]] = pc
            elif mn == '.org':
                pc = self.org(pc, args, line)
            else:
                pc += self.size(mn, args, line)
        # pass 2
        words = {}
        self.dmem = {}
        pc = 0
        for line, mn, args in prims:
            if mn == '.dmem':
                base = self.ev(args[0], line)
                for i, a in enumerate(args[1:]):
                    adr = base + i
                    if not (0 <= adr < 128 or 144 <= adr < 256) or adr in self.dmem:   # cd-dm-hi: 128-143 are the registers
                        raise AsmError(f'line {line}: bad or overlapping .dmem address {adr}')
                    self.dmem[adr] = self.ev(a, line) & 0xFFFFFFF
                continue
            if mn in ('label', '.equ'):
                continue
            if mn == '.org':
                pc = self.org(pc, args, line); continue
            self.cur_pc = pc
            for w in self.encode(mn, args, line):
                if pc in words:
                    raise AsmError(f'line {line}: overlap at {pc}')
                words[pc] = w & 0xFFFFF
                pc += 1
        return words

    def encode(self, mn, args, line):
        try:
            if mn == '.word':
                return [self.ev(a, line) & 0xFFFFF for a in args]
            if mn == 'nop':
                return [0]
            if mn in ('add', 'sub', 'and', 'or', 'xor'):
                return [word(OPS[mn], reg(args[0]), reg(args[1]), reg(args[2]))]
            if mn in ('addi', 'andi', 'ori'):
                v = self.ev(args[2], line)
                if mn == 'addi' and not -64 <= v <= 63: raise AsmError(f'addi immediate {v} out of range')
                if mn != 'addi' and not 0 <= v <= 127: raise AsmError(f'{mn} immediate {v} out of range')
                return [word(OPS[mn], reg(args[0]), reg(args[1]), v)]
            if mn == 'mov':
                return [word(OPS['addi'], reg(args[0]), reg(args[1]), 0)]
            if mn in SHF:
                return [word(OPS['shf'], reg(args[0]), reg(args[1]), SHF[mn])]
            if mn == 'li':
                a = reg(args[0]); v = self.ev(args[1], line) & 0xFFFFFFFF
                if a == 0: raise AsmError('r0 is constant zero')
                chunks = []
                while True:
                    chunks.append(v & 0x7FF); v >>= 11
                    if v == 0: break
                chunks.reverse()
                if line in self.fwd and len(chunks) != 1: raise AsmError('forward label value >= 2048')
                out = [(OPS['limm'] << 15) | (a << 11) | chunks[0]]
                out += [(OPS['lsh'] << 15) | (a << 11) | c for c in chunks[1:]]
                return out
            if mn == 'cmp':
                return [word(OPS['cmp'], 0, reg(args[0]), reg(args[1]))]
            if mn == 'cmpi':
                v = self.ev(args[1], line)
                if not 0 <= v <= 127: raise AsmError(f'cmpi immediate {v} out of range (use li + cmp)')
                return [word(OPS['cmpi'], 0, reg(args[0]), v)]
            if mn == 'btst':
                return [word(OPS['btst'], 0, reg(args[0]), self.ev(args[1], line) & 31)]
            if mn in ('bset', 'bclr'):
                return [word(OPS[mn], reg(args[0]), reg(args[1]), self.ev(args[2], line) & 31)]
            if mn in COND:
                t = self.labels.get(args[0])
                if t is None: raise AsmError(f'unknown label {args[0]}')
                if t >> 12 != self.cur_pc >> 12 and not self.no_range:   # cd-rom-page: a branch keeps the PC's page (bit 12 up)
                    raise AsmError(f'branch at {self.cur_pc} to {args[0]} = {t}: another 4,096-word page')
                return [(OPS['br'] << 15) | (COND[mn] << 12) | (t & 0xFFF)]
            if mn == 'call':
                t = self.labels.get(args[0])
                if t is None: raise AsmError(f'unknown label {args[0]}')
                return [(OPS['call'] << 15) | t]
            if mn == 'ret':
                return [OPS['ret'] << 15]
            if mn == 'in':
                return [word(OPS['in'], reg(args[0]), 0, self.ev(args[1], line))]
            if mn == 'out':
                return [word(OPS['out'], 0, reg(args[1]), self.ev(args[0], line))]
            if mn in ('ld', 'ldt'):
                m = re.fullmatch(r'\[\s*(r\d+)\s*(?:\+\s*(.+))?\]', args[1])
                return [word(OPS[mn], reg(args[0]), reg(m.group(1)), self.ev(m.group(2) or '0', line))]
            if mn == 'st':
                m = re.fullmatch(r'\[\s*(r\d+)\s*(?:\+\s*(.+))?\]', args[0])
                return [word(OPS['st'], reg(args[1]), reg(m.group(1)), self.ev(m.group(2) or '0', line))]
            if mn == 'wait':
                return [word(OPS['wait'], reg(args[0]), 0, reg(args[1]))]
        except AsmError as e:
            raise AsmError(f'line {line}: {e}')
        raise AsmError(f'line {line}: unknown mnemonic {mn}')


CONTROL = ('b', 'beq', 'bne', 'blo', 'bhs', 'bmi', 'bhi', 'bls', 'call', 'ret')
SYNC = ('in', 'out', 'wait')          # seen outside the sub-CPU: must issue on the same clock
SETS_FLAGS = ('add', 'sub', 'addi', 'mov', 'cmp', 'cmpi', 'btst')


def io_timing_check(ref, new, limit=2_000_000):
    """--pack's check (coordinator, 2026-12-18): ref (unpacked) and new (packed) are assembled Asm objects. Both are
    walked from the first instruction in lockstep, every pair of conditional-branch outcomes followed, calls and returns
    on a stack.  Required, on every path: the same register / ALU / memory / I/O instructions in the same order (control
    flow may differ), every IN / OUT / WAIT on the same clock (4 per instruction word, LD +1, LDT +2), no flag-setting
    instruction pending on either side at a branch, both branches the same condition, .word / .dmem data the same.
    Returns a list of problems (empty: exact)."""
    def prog(asm):
        ins, at = [], {}
        for line, mn, args in asm.prims:
            if mn == 'label':
                at[args[0]] = len(ins)
            elif mn in ('.equ', '.dmem', '.org'):
                if mn == '.org' and ins:
                    ins.append((line, '.org', args))
            else:
                ins.append((line, mn, args))
        cost = []
        for line, mn, args in ins:
            n = asm.size(mn, args, line) if mn == 'li' else 1
            cost.append(4 * n + (1 if mn == 'ld' else 2 if mn == 'ldt' else 0))
        return ins, at, cost
    A, B = prog(ref), prog(new)
    bad = []
    dat = lambda asm: [(mn, tuple(a.strip() for a in args)) for _, mn, args in asm.prims if mn == '.word']
    if dat(ref) != dat(new) or ref.dmem != new.dmem:   # .dmem by address (cd-rom-page moves files)
        bad.append('.word / .dmem data differ')
    key = lambda x: (x[1], tuple(a.strip() for a in x[2]))
    seen, work, n = set(), [(0, 0, (), (), (), (), 0, 0)], 0
    while work and len(bad) < 10:
        ia, ib, sa, sb, qa, qb, ta, tb = work.pop()
        while True:
            n += 1
            if n > limit:
                return bad + [f'walk did not finish in {limit} steps']
            insA, insB = A[0][ia] if ia is not None else None, B[0][ib] if ib is not None else None
            brA = insA is not None and insA[1] in COND and insA[1] != 'b'
            brB = insB is not None and insB[1] in COND and insB[1] != 'b'
            if brA and brB:
                if insA[1] != insB[1]:
                    bad.append(f'branch condition: ref line {insA[0]} {insA[1]} / packed line {insB[0]} {insB[1]}'); break
                pend = [k for k, _ in qa + qb if k[0] in SETS_FLAGS]
                if pend:
                    bad.append(f'flag-setting {pend[0]} pending at the branch of ref line {insA[0]} / packed line {insB[0]}'); break
                m = min([ta, tb] + [t for _, t in qa + qb])
                st = (ia, ib, sa, sb, tuple((k, t - m) for k, t in qa), tuple((k, t - m) for k, t in qb), ta - m, tb - m)
                if st in seen:
                    break
                seen.add(st)
                for ja, jb in ((A[1][insA[2][0]], B[1][insB[2][0]]), (ia + 1, ib + 1)):
                    work.append((ja, jb, sa, sb, qa, qb, ta + 4, tb + 4))
                break
            if ia is None and ib is None:
                if qa or qb:
                    bad.append('one side has instructions left at the end of a path')
                break
            # advance a side that is not waiting at a branch: the earlier one
            side = 'a' if (not brA and ia is not None) and (brB or ib is None or ta <= tb) else 'b'
            P, i, stk, q, t = (A, ia, sa, qa, ta) if side == 'a' else (B, ib, sb, qb, tb)
            if i is None or (side == 'a' and brA) or (side == 'b' and brB):
                bad.append(f'paths part: ref at {insA}, packed at {insB}'); break
            line, mn, args = P[0][i]
            if mn == '.org' or mn == '.word':
                bad.append(f'{"ref" if side == "a" else "packed"} runs into {mn} at line {line}'); break
            back = False
            if mn == 'b':
                j = P[1][args[0]]; back = j <= i; i = j; t += 4
            elif mn == 'call':
                stk = stk + (i + 1,); i = P[1][args[0]]; t += 4
            elif mn == 'ret':
                t += 4
                if stk:
                    i = stk[-1]; stk = stk[:-1]
                else:
                    i = None
            else:
                q = q + ((key(P[0][i]), t),); t += P[2][i]; i += 1
            if side == 'a':
                ia, sa, qa, ta = i, stk, q, t
            else:
                ib, sb, qb, tb = i, stk, q, t
            while qa and qb:
                (ka, xa), (kb, xb) = qa[0], qb[0]
                qa, qb = qa[1:], qb[1:]
                if ka != kb:
                    bad.append(f'instruction differs: ref {ka} / packed {kb}'); break
                if ka[0] in SYNC and xa != xb:
                    bad.append(f'{ka[0]} {", ".join(ka[1])} on a different clock: ref {xa} / packed {xb} ({xb - xa:+d})'); break
            if bad and bad[-1].startswith(('instruction differs', 'in ', 'out ', 'wait ')):
                break
            if back:       # a loop without a branch in it (the main loop's WAIT): stop at a repeat
                m = min([ta, tb] + [x for _, x in qa + qb])
                st = ('b', ia, ib, sa, sb, tuple((k, x - m) for k, x in qa), tuple((k, x - m) for k, x in qb), ta - m, tb - m)
                if st in seen:
                    break
                seen.add(st)
    io_timing_check.states = len(seen)
    return bad


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('source')
    ap.add_argument('--hex'); ap.add_argument('--vhdl'); ap.add_argument('--list')
    ap.add_argument('--depth', type=int, default=2048); ap.add_argument('--dhex')
    ap.add_argument('--drop-dead', action='store_true')
    ap.add_argument('--merge-tails', action='store_true')
    ap.add_argument('--pack', action='store_true')
    ap.add_argument('--no-check', action='store_true', help='skip the --pack I/O-timing check (a mutant run only)')
    a = ap.parse_args()
    asm = Asm()
    asm.drop_dead = a.drop_dead
    asm.merge_tails = a.merge_tails
    asm.pack = a.pack
    def load(path, depth=0):
        import os
        out = []
        for line in open(path).read().split('\n'):
            m = re.match(r'\s*\.include\s+"([^"]+)"', line)
            if m:
                if depth > 8: sys.exit('include depth')
                out += load(os.path.join(os.path.dirname(path), m.group(1)), depth + 1)
            else:
                out.append(line)
        return out
    try:
        words = asm.assemble('\n'.join(load(a.source)))
        if a.pack and not a.no_check:
            ref = Asm(); ref.drop_dead = a.drop_dead; ref.merge_tails = a.merge_tails; ref.no_range = True
            ref.assemble('\n'.join(load(a.source)))
            bad = io_timing_check(ref, asm)
            if bad:
                sys.exit(f'{a.source}: --pack check failed:\n  ' + '\n  '.join(bad))
            print(f'{a.source}: --pack check: same instructions, every IN / OUT / WAIT on the same clock '
                  f'({io_timing_check.states} path states)')
    except AsmError as e:
        sys.exit(f'{a.source}: {e}')
    top = max(words) + 1 if words else 0
    if top > a.depth:
        sys.exit(f'program {top} words > depth {a.depth}')
    print(f'{a.source}: {len(words)} words, top {top} of {a.depth}' + (' (pack: unreached ~%d, retarget %d, hoist %d)' % Asm.pack_stats if a.pack else ''))
    if a.hex:
        with open(a.hex, 'w') as f:
            for i in range(a.depth):
                f.write(f'{words.get(i, 0):05x}\n')
    if a.vhdl:
        with open(a.vhdl, 'w') as f:
            f.write('-- generated by scripts/cd_fw_asm.py from ' + a.source + '\n')
            f.write('(\n' + ',\n'.join(f'      {i} => x"{w:05x}"' for i, w in sorted(words.items())) +
                    ',\n      others => x"00000")\n')
    if a.dhex:
        with open(a.dhex, 'w') as f:
            for i in range(256 if asm.dmem and max(asm.dmem) >= 128 else 128):   # cd-dm-hi: 256 when the upper words are used
                f.write(f'{asm.dmem.get(i, 0):07x}\n')
    if a.list:
        with open(a.list, 'w') as f:
            for name, adr in sorted(asm.labels.items(), key=lambda x: x[1]):
                f.write(f'{adr:4d} {name}\n')


if __name__ == '__main__':
    main()
