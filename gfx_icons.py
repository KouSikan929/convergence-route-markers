"""Add the route icons to the world map menu (02_120_worldmap.gfx).
Sprite 171 of that file holds one frame per iconId; we fill empty frames with plain vector shapes,
so no texture has to be touched. usage: gfx_icons.py <in.gfx> <out.gfx> <routes.json> <icons.json>"""
import struct, sys, json, math
SPRITE = 171
src, dst, routes, icons = sys.argv[1:5]
R = json.load(open(routes, encoding='utf-8'))
b = open(src, 'rb').read()
assert b[:3] == b'GFX', 'expected an uncompressed gfx'

def tags(b, o, end):
    while o < end:
        h = struct.unpack_from('<H', b, o)[0]; c, n, s = h >> 6, h & 63, o; o += 2
        if n == 63: n = struct.unpack_from('<I', b, o)[0]; o += 4
        yield c, s, o, o + n
        o += n
        if c == 0: return
def tag(c, d, long=False):
    if len(d) >= 63 or long: return struct.pack('<HI', c << 6 | 63, len(d)) + d
    return struct.pack('<H', c << 6 | len(d)) + d
class Bits:
    def __init__(s): s.v = []
    def u(s, x, n): s.v += [(x >> (n - 1 - i)) & 1 for i in range(n)]
    def s(s, x, n): s.u(x & ((1 << n) - 1), n)
    def out(s):
        v = s.v + [0] * (-len(s.v) % 8)
        return bytes(int(''.join(map(str, v[i:i + 8])), 2) for i in range(0, len(v), 8))
def need(*xs): return max(max(abs(x).bit_length() for x in xs) + 1, 2)
def shape(cid, color, path):
    """one filled closed path; path = [(x,y)] or [((cx,cy),(x,y))] after the first point, in twips"""
    pts = [path[0]] + [p for q in path[1:] for p in (q if isinstance(q[0], tuple) else [q])]
    x0, x1 = min(p[0] for p in pts), max(p[0] for p in pts); y0, y1 = min(p[1] for p in pts), max(p[1] for p in pts)
    r = Bits(); n = need(x0, x1, y0, y1); r.u(n, 5); [r.s(v, n) for v in (x0, x1, y0, y1)]
    d = struct.pack('<H', cid) + r.out() + bytes([1, 0x00]) + bytes(color) + bytes([0])     # 1 solid fill, 0 lines
    s = Bits(); s.u(1, 4); s.u(0, 4)                                                        # fill bits 1, line bits 0
    n = need(*path[0]); s.u(0, 1); s.u(0b00101, 5); s.u(n, 5); s.s(path[0][0], n); s.s(path[0][1], n); s.u(1, 1)   # FillStyle1 + MoveTo
    cur = path[0]
    for q in path[1:]:
        if isinstance(q[0], tuple):
            a = (q[0][0] - cur[0], q[0][1] - cur[1]); c = (q[1][0] - q[0][0], q[1][1] - q[0][1]); n = need(*a, *c)
            s.u(0b10, 2); s.u(n - 2, 4); [s.s(v, n) for v in a + c]; cur = q[1]
        else:
            e = (q[0] - cur[0], q[1] - cur[1]); n = need(*e)
            s.u(0b11, 2); s.u(n - 2, 4); s.u(1, 1); s.s(e[0], n); s.s(e[1], n); cur = q
    assert cur == path[0], 'path not closed'
    s.u(0, 6)
    return tag(2, d + s.out())
T = 20
def circle(r):
    r *= T; k = r / math.cos(math.pi / 8); f = lambda rad, a: (round(rad * math.cos(a)), round(rad * math.sin(a)))
    return [f(r, 0)] + [(f(k, (i + .5) * math.pi / 4), f(r, ((i + 1) % 8) * math.pi / 4)) for i in range(8)]
def poly(*p, s=1.0):
    q = [(round(x * s * T), round(y * s * T)) for x, y in p]; return q + [q[0]]
square = lambda h: poly((-h, -h), (h, -h), (h, h), (-h, h))
diamond = lambda h: poly((0, -h), (h, 0), (0, h), (-h, 0))
DIGIT = {  # drawn without holes, 10 x 16 units
 1: ((-3, -5), (1, -8), (3, -8), (3, 8), (-.5, 8), (-.5, -3.5), (-3, -2)),
 2: ((-5, -8), (5, -8), (5, 1.5), (-2, 1.5), (-2, 5), (5, 5), (5, 8), (-5, 8), (-5, -1.5), (2, -1.5), (2, -5), (-5, -5)),
 3: ((-5, -8), (5, -8), (5, 8), (-5, 8), (-5, 5), (2, 5), (2, 1.5), (-3, 1.5), (-3, -1.5), (2, -1.5), (2, -5), (-5, -5)),
 4: ((-5, -8), (-2, -8), (-2, -1), (2, -1), (2, -8), (5, -8), (5, 8), (2, 8), (2, 2), (-5, 2)),
 5: ((-5, -8), (5, -8), (5, -5), (-2, -5), (-2, -1.5), (5, -1.5), (5, 8), (-5, 8), (-5, 5), (2, 5), (2, 1.5), (-5, 1.5))}

body = next((s, o, e) for c, s, o, e in tags(b, 8 + (5 + 4 * (b[8] >> 3) + 7) // 8 + 4, len(b)) if c == 39 and struct.unpack_from('<H', b, o)[0] == SPRITE)
used = set()
for c, s, o, e in tags(b, 8 + (5 + 4 * (b[8] >> 3) + 7) // 8 + 4, len(b)):
    if c in (2, 22, 32, 39, 83, 1009, 37): used.add(struct.unpack_from('<I' if c == 1009 else '<H', b, o)[0])
cid = 3000; assert not any(3000 <= u < 3400 for u in used)
defs = b''
def new(color, path):
    global cid, defs
    defs += shape(cid, color, path); cid += 1; return cid - 1
BLACK, WHITE = (24, 20, 16), (255, 250, 235)
disc = [new(BLACK, circle(19)), new(WHITE, circle(17))]; digit = {k: (new(WHITE, poly(*v, s=.95)), new(BLACK, poly(*v, s=.95))) for k, v in DIGIT.items()}
sq = [new(BLACK, square(11.5)), new(WHITE, square(10))]; book = [new(BLACK, poly((-14, -10), (14, -10), (14, 11), (-14, 11))), new(WHITE, poly((-12.5, -8.5), (12.5, -8.5), (12.5, 9.5), (-12.5, 9.5)))]
page = [(x, y) for x, y in ((-11, -7), (-1, -5), (-1, 8), (-11, 6))]; di = [new(BLACK, diamond(15)), new(WHITE, diamond(12.8))]
dash0 = new(BLACK, poly((-6, -56), (6, -56), (6, 56), (-6, 56))); arrow0 = new(BLACK, poly((0, -23), (18, 11), (-18, 11)))   # drawn pointing north; the row's angle turns it
GREEN = (46, 204, 64)
def grow(p, d):
    "outline of a polygon pushed outwards by d (mitred)"
    n = len(p); area = sum(p[i][0] * p[(i + 1) % n][1] - p[(i + 1) % n][0] * p[i][1] for i in range(n)); sg = 1 if area > 0 else -1; out = []
    for i in range(n):
        a, b, c = p[i - 1], p[i], p[(i + 1) % n]; ns = []
        for u, v in ((a, b), (b, c)):
            l = math.hypot(v[0] - u[0], v[1] - u[1]); ns.append((sg * (v[1] - u[1]) / l, -sg * (v[0] - u[0]) / l))
        k = 1 + ns[0][0] * ns[1][0] + ns[0][1] * ns[1][1]; out.append((b[0] + d * (ns[0][0] + ns[1][0]) / k, b[1] + d * (ns[0][1] + ns[1][1]) / k))
    return out
TICK = [(x * 1.0 + 11, y * 1.0 + 9) for x, y in ((-9, 0), (-5.5, -3.5), (-1.5, .5), (7, -9), (10.5, -5.5), (-1.5, 7.5))]
tick = [new(BLACK, poly(*grow(TICK, 2.6))), new(WHITE, poly(*grow(TICK, 1.3))), new(GREEN, poly(*TICK))]   # "already taken"
free = list(range(603, 729)) + list(range(758, 900)) + list(range(262, 347)) + list(range(140, 208)) + list(range(412, 499)) + list(range(121, 138))[1:]; frames = {}; table = []
SIZE = {'r': 1.45, 'a': 1.75, 'w': 1.7, 'g': 1.75}       # about as large as a grace on the map
def frame(chars, k=1): f = free.pop(0); frames[f] = chars; scale[f] = k; return f
scale = {}
def matrix(k):
    if k == 1: return b'\0'
    q = Bits(); q.u(1, 1); q.u(19, 5); q.s(round(k * 65536), 19); q.s(round(k * 65536), 19); q.u(0, 1); q.u(0, 5); return q.out()
for r in R:
    rgb = tuple(int(r['color'][i:i + 2], 16) for i in (1, 3, 5)); big = new(rgb, circle(14.6)); row = {}
    light = .299 * rgb[0] + .587 * rgb[1] + .114 * rgb[2] > 150; parts = {}
    if any(i['type'] == 'r' for i in r['items']):
        for k in range(1, 6): parts[f'r{k}'] = disc + [big, digit[k][light]]
    parts['a'] = sq + [new(rgb, square(7.6))]; parts['w'] = di + [new(rgb, diamond(9.4))]
    parts['g'] = book + [new(rgb, poly(*page)), new(rgb, poly(*[(-x, y) for x, y in page]))]          # the class guide: an open book
    for k, ch in parts.items(): row[k] = frame(ch, SIZE[k[0]]); row[k + '_ok'] = frame(ch + tick, SIZE[k[0]])
    row['dash'] = frame([dash0, new(rgb, poly((-3.6, -54), (3.6, -54), (3.6, 54), (-3.6, 54)))])
    row['arrow'] = frame([dash0, arrow0, new(rgb, poly((-3.6, -54), (3.6, -54), (3.6, 54), (-3.6, 54))), new(rgb, poly((0, -17), (13, 8), (-13, 8)))])
    table.append(row)
# two test icons made from an image the game already has (char 0x84): as it is, and tinted green
IMG = bytes.fromhex('061001008403c5000080002e7a4f40')
table.append({'plain': frame(IMG), 'tint': frame(bytes([0x0e]) + IMG[1:] + (lambda q: ([q.u(0, 1), q.u(1, 1), q.u(10, 4)] + [q.s(v, 10) for v in (0, 256, 0, 256)]) and q.out())(Bits()))})
# rebuild the sprite
s, o, e = body; out = b[o:o + 4]; fr = 1; live = 0; seen = False
occupied = set()
for c, ts, to, te in tags(b, o + 4, e):
    if c in (26, 70): occupied.add(fr)
    if c == 1: fr += 1
assert not occupied & set(frames), 'frame in use'
fr = 1; start = True
for c, ts, to, te in tags(b, o + 4, e):
    if start:                                   # first tag of this frame
        out += b''.join(tag(28, struct.pack('<H', d)) for d in range(1, live + 1)); live = 0
        if fr in frames:
            if isinstance(frames[fr], bytes): out += tag(70, frames[fr]); live = 1; start = False; out += b[ts:te]; fr += c == 1; start = c == 1; continue
            for d, ch in enumerate(frames[fr], 1): out += tag(26, struct.pack('<BHH', 6, d, ch) + matrix(scale[fr]))
            live = len(frames[fr])
        start = False
    out += b[ts:te]
    if c == 1: fr += 1; start = True
new_b = b[:s] + defs + tag(39, out, True) + b[e:]
new_b = new_b[:4] + struct.pack('<I', len(new_b)) + new_b[8:]
open(dst, 'wb').write(new_b); json.dump(table, open(icons, 'w'))
print('icons', len(frames), 'shapes', cid - 3000, 'size', len(b), '->', len(new_b))
