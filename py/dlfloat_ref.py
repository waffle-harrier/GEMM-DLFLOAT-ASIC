"""Bit-exact DLFloat16 golden model (exact rational arithmetic, then one rounding)."""
from fractions import Fraction
import math, random

NAN, ZERO = 0x7FFF, 0x0000

def is_nan(x):  return (x & 0x7FFF) == 0x7FFF
def is_zero(x): return ((x >> 9) & 0x3F) == 0

def dec(x):
    e = (x >> 9) & 0x3F
    if e == 0: return Fraction(0)
    v = Fraction(512 + (x & 0x1FF), 512) * Fraction(2) ** (e - 31)
    return -v if x >> 15 else v

def enc(v):
    if v == 0: return ZERO
    s = 1 if v < 0 else 0
    a = abs(v)
    E = a.numerator.bit_length() - a.denominator.bit_length()
    while a >= Fraction(2) ** (E + 1): E += 1
    while a < Fraction(2) ** E:        E -= 1
    q = a / Fraction(2) ** E * 512                 # [512, 1024)
    r = math.floor(q + Fraction(1, 2))             # nearest, ties away (magnitude)
    if r == 1024: r, E = 512, E + 1
    ex = E + 31
    if ex >= 64: return NAN
    if ex <= 0:  return ZERO
    x = (s << 15) | (ex << 9) | (r - 512)
    return NAN if (x & 0x7FFF) == 0x7FFF else x

def mul(a, b):
    if is_nan(a) or is_nan(b): return NAN
    if is_zero(a) or is_zero(b): return ZERO
    return enc(dec(a) * dec(b))

def add(a, b):
    if is_nan(a) or is_nan(b): return NAN
    return enc(dec(a) + dec(b))

def from_float(f):
    return enc(Fraction(f))

def to_float(x):
    return float("nan") if is_nan(x) else float(dec(x))

def gemm(A, B, N):
    """Same accumulation order as the output-stationary array: k = 0..N-1,
    product rounded to DLFloat, then accumulated with a rounded DLFloat add."""
    C = [[0] * N for _ in range(N)]
    for i in range(N):
        for j in range(N):
            acc = ZERO
            for k in range(N):
                acc = add(acc, mul(A[i][k], B[k][j]))
            C[i][j] = acc
    return C

def rand_dlf(rng, mode):
    if mode == "narrow":      # sane magnitudes (about 2^-6 .. 2^6)
        e = rng.randint(25, 37)
    else:                     # full range, incl. zero/overflow-prone exponents
        e = rng.choice([0, 1, 2, 62, 63] + [rng.randint(0, 63) for _ in range(6)])
    return (rng.getrandbits(1) << 15) | (e << 9) | rng.choice([0, 1, 255, 256, 510, 511, rng.getrandbits(9)])

if __name__ == "__main__":
    import sys
    N = int(sys.argv[1]) if len(sys.argv) > 1 else 4
    rng = random.Random(1)
    # ---- unit vectors: a b mul(a,b) add(a,b)
    with open("unit_vec.txt", "w") as f:
        for it in range(200000):
            mode = "narrow" if it % 2 else "full"
            a, b = rand_dlf(rng, mode), rand_dlf(rng, mode)
            if it % 5 == 0:   # force near-cancellation / equal exponents
                b = (a ^ 0x8000) ^ rng.choice([0, 0, 1, 2, 3, 1 << 8])
            f.write(f"{a:04x} {b:04x} {mul(a,b):04x} {add(a,b):04x}\n")
    # ---- GEMM vectors
    for name, mode in (("narrow", "narrow"), ("full", "full")):
        nt = 200
        with open(f"gemm_{name}.txt", "w") as f:
            for _ in range(nt):
                A = [[rand_dlf(rng, mode) for _ in range(N)] for _ in range(N)]
                B = [[rand_dlf(rng, mode) for _ in range(N)] for _ in range(N)]
                C = gemm(A, B, N)
                row = [x for M in (A, B, C) for r in M for x in r]
                f.write(" ".join(f"{x:04x}" for x in row) + "\n")
    print("ok")
