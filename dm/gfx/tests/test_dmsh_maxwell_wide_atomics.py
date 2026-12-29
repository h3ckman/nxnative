"""Maxwell's 64-bit integer atomics (RED, ATOM, ATOMS with .U64 / .S64) through the production chain.

The value is the register pair SrcB, SrcB | 1 and the old one goes to Dest, Dest | 1. Field positions come from InstDecoders (envytools gm107). Expected values are Python's.
GPU cases take their operands from shared memory, so nothing folds.
"""
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parent))
from test_dmsh_maxwell_ftz import EXIT, code, s2r_tid
from test_dmsh_ampere_alu import guest_atomics
from test_dmsh_ampere_orin import RUNNER, chain_rewrites, run_op
import test_dmsh_maxwell_prmt as prmt

ADD, MIN, MAX, AND, OR, XOR, EXCH = 0, 1, 2, 5, 6, 7, 8
MASK = (1 << 64) - 1
FOLD = {ADD: lambda a, b: a + b & MASK, AND: lambda a, b: a & b, OR: lambda a, b: a | b, XOR: lambda a, b: a ^ b}


def red(op, size, a=8, b=2): return 0xebf9000000070000 | b | a << 8 | size << 20 | op << 23                  # RED.E.<op>.<size> [Ra], Rb
def atom(op, size, rd=4, a=8, b=2): return 0xed01000000070000 | rd | a << 8 | b << 20 | size << 49 | op << 52   # ATOM.E.<op>.<size> Rd, [Ra], Rb
def atoms(op, size, rd=4, a=8, b=2): return 0xec00000000070000 | rd | a << 8 | b << 20 | size << 28 | op << 52  # ATOMS.<op>.<size> Rd, [Ra], Rb
def lds(rd, off): return 0xef4c000000070000 | rd | 8 << 8 | off << 20
def sts(rd, off): return 0xef5c000000070000 | rd | 8 << 8 | off << 20


def program(atomic):
    """A lane's eight words: the pair in shared memory, the value, the old pair, the pair after"""
    return code(s2r_tid(9), 0x3848000000070008 | 9 << 8 | 5 << 20, lds(2, 8), lds(3, 12), atomic, lds(6, 0), lds(7, 4),   # SHL R8, R9, 5
                sts(4, 16), sts(5, 20), sts(6, 24), sts(7, 28), EXIT)


@unittest.skipUnless(os.environ.get('DMSH_TEST_XLATE'), 'set DMSH_TEST_XLATE to the translator')
class MaxwellWideAtomics(unittest.TestCase):
    translate = prmt.MaxwellPrmt.translate

    def test_each_form_is_two_atomics(self):
        for form, sizes in ((red, (2, 5)), (atom, (2, 5)), (atoms, (2, 3))):   # .U64 and .S64: 2 and 5 in RED and ATOM, 2 and 3 in ATOMS
            for size in sizes:
                for op, name in ((ADD, 'add'), (AND, 'and'), (OR, 'or'), (XOR, 'xor')):
                    with self.subTest(form=form.__name__, op=name, size=size):
                        self.assertEqual(guest_atomics(self.translate(program(form(op, size))), name), 2)

    @unittest.skipUnless(sys.platform == 'darwin' and shutil.which('xcrun'), 'needs Metal')
    def test_shared_memory_on_gpu(self):
        pairs = [(0xffffffff, 1), (MASK, 1), (1 << 32, MASK), (0x1fffffff0, 0x200000020), (0xf0f0123400ff5678, 0x3c3cffff0f0f00ff), (0, 0)]
        rows = [[a & 0xffffffff, a >> 32, b & 0xffffffff, b >> 32] for a, b in pairs]
        with tempfile.TemporaryDirectory(prefix='maxwell_wide_') as tmp:
            work = Path(tmp)
            (work / 'run.m').write_text(RUNNER)
            subprocess.run(['clang', '-fobjc-arc', '-O1', str(work / 'run.m'), '-framework', 'Metal', '-framework', 'Foundation', '-o', str(work / 'run')], check=True, capture_output=True)
            steps, xc = chain_rewrites()
            for op, fold in FOLD.items():
                with self.subTest(op=op):
                    o = dict(name=f'atoms_{op}', arch='sm50', program=program(atoms(op, 2)), ins=['u'] * 4, outs=['u'] * 4, rows_in=rows)
                    want = [[a & 0xffffffff, a >> 32, fold(a, b) & 0xffffffff, fold(a, b) >> 32] for a, b in pairs]
                    stage, got = run_op(o, work, work / 'run', steps, xc, dict(os.environ))
                    self.assertEqual(stage, 'ok', got)
                    self.assertEqual(got[:len(rows)], want)


if __name__ == '__main__': unittest.main()
