"""usage: make_patch.py <folder with a.* (original) and b.* (ours)> <points.json> <menu.json> <out>   format: see patcher.cs"""
import sys, json, struct, hashlib, zlib
tmp, points, menu, out = sys.argv[1:5]; MIN = 12
def delta(a, b):
    ix = {}
    for i in range(len(a) - MIN, -1, -1): ix.setdefault(a[i:i + MIN], []).append(i)
    for v in ix.values(): v.reverse(); del v[64:]                      # first places only; runs of zeros have thousands
    res = [hashlib.sha256(a).digest(), hashlib.sha256(b).digest(), struct.pack('<i', len(b))]; p = lit = 0; near = 0; lits = 0
    def size(i, p):
        n = MIN; step = 4096
        while step:
            while a[i + n:i + n + step] == b[p + n:p + n + step] and p + n + step <= len(b) and i + n + step <= len(a): n += step
            step //= 2
        return n
    def emit(end, off, n):
        nonlocal lits; res.append(struct.pack('<i', end - lit) + b[lit:end] + struct.pack('<ii', off, n)); lits += end - lit
    while p < len(b):
        c = ix.get(b[p:p + MIN], []) if p + MIN <= len(b) else []
        k = near + p                                                   # the place right after the last copy is the most likely one
        if 0 <= k <= len(a) - MIN and a[k:k + MIN] == b[p:p + MIN]: c = [k] + c
        if not c: p += 1; continue
        n, i = max((size(i, p), i) for i in c); emit(p, i, n); near = i - p; p += n; lit = p
    if lit < len(b): emit(len(b), 0, 0)
    r = b''.join(res); q = 68; o = b''                                 # check
    while len(o) < len(b): n, = struct.unpack_from('<i', r, q); o += r[q + 4:q + 4 + n]; i, m = struct.unpack_from('<ii', r, q + 4 + n); o += a[i:i + m]; q += 12 + n
    assert o == b and q == len(r); return r, lits
def texts(t): return struct.pack('<i', len(t)) + b''.join(struct.pack('<ii', int(k), len(s)) + s for k, v in sorted(t.items(), key=lambda x: int(x[0])) for s in [v.encode('utf-8')])
P = {}
for k in ('param', 'event', 'talk', 'map'):
    a, b = (open(f'{tmp}/{s}.{k}', 'rb').read() for s in 'ab'); P[k], n = delta(a, b); print(f'{k}: {len(a)} -> {len(b)} bytes, {n} of them ours')
P['place'] = texts(json.load(open(points, encoding='utf-8'))['texts']); P['menu'] = texts(json.load(open(menu, encoding='utf-8'))['texts'])
raw = struct.pack('<i', len(P)) + b''.join(bytes([len(k)]) + k.encode() + struct.pack('<i', len(v)) + v for k, v in P.items())
z = zlib.compressobj(9, zlib.DEFLATED, -15); z = z.compress(raw) + z.flush(); open(out, 'wb').write(z); print('patch', len(raw), '->', len(z), 'bytes')
