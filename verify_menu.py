"""Runs the built menu and event script in a small simulator and compares with what they should do (written apart from menu.py).
usage: verify_menu.py <routes.json> <dump.json> <points.json>"""
import json, struct, sys, random, itertools, collections
R = json.load(open(sys.argv[1], encoding='utf-8')); D = json.load(open(sys.argv[2], encoding='utf-8')); P = json.load(open(sys.argv[3], encoding='utf-8'))
H = dict(g=63500, r=63501, a=63502, w=63503); KINDS = 'v r r_ok a a_ok w w_ok g g_ok'.split()
res = lambda c, k: 63550 + 9 * c + KINDS.index(k)
def want(c, F):
    on = lambda f: f in F; hidden = on(63510 + c); v = not hidden and (on(63505) or any(map(on, R[c]['flags']))); o = {'v': v}
    for k in 'raw': o[k] = v and not on(H[k]); o[k + '_ok'] = o[k] and not on(63504)
    o['g'] = not hidden and not on(H['g']); o['g_ok'] = o['g'] and not on(63504); return o
def run(ins, F):
    i = writes = 0
    while True:
        b, n, a = ins[i]; a = bytes.fromhex(a); i += 1
        if (b, n) == (1003, 1): k, on, t, f = struct.unpack('<BBBxI', a); i += k if (f in F) == bool(on) else 0
        elif (b, n) == (1000, 3): i += a[0]
        elif (b, n) == (2003, 66): _, f, v = struct.unpack('<III', a); writes += 1; assert 63550 <= f < 63793, f; (F.add if v else F.discard)(f)
        elif (b, n) == (1001, 0): w = struct.unpack('<f', a)[0]; assert .1 < w < 3
        elif (b, n) == (1000, 4): assert i == len(ins); return writes
        else: raise SystemExit(f'unknown instruction {b}[{n}]')
random.seed(1); n = 0
for c, r in enumerate(R):
    ins = D['events'][str(63900 + c)]; sw = [63500, 63501, 63502, 63503, 63504, 63505, 63510 + c] + r['flags']
    for bits in itertools.product((0, 1), repeat=len(sw)):
        F = {f for f, b in zip(sw, bits) if b} | {res(c, k) for k in KINDS if random.random() < .5}; run(ins, F); w = want(c, F)
        assert {k: res(c, k) in F for k in KINDS} == w, (r['cls'], bits); assert run(ins, F) == 0, 'writes again although nothing changed'; n += 1
assert sorted(struct.unpack('<III', bytes.fromhex(x))[1] for x in D['starts']) == list(range(63900, 63927)); print('script: ', n, 'switch settings right, no write when nothing changes')

# --- menu: expressions, as far as our menus use them
T = D['texts']; T['15000460'] = '离开'
def ev(h, F, pick, called):
    b = bytes.fromhex(h); i = 0; s = []
    while True:
        c = b[i]; i += 1
        if c == 0xa1: assert len(s) == 1 and i == len(b), h; return s[0]
        if c < 0x80: s.append(c - 64)
        elif c == 0x82: s.append(struct.unpack_from('<i', b, i)[0]); i += 4
        elif c == 0x81: s.append(struct.unpack_from('<d', b, i)[0]); i += 8
        elif c == 0x84: f = s.pop(); s.append({23: pick, 103: 9.0}[f])
        elif c == 0x85: a = s.pop(); f = s.pop(); assert f in (15, 58, 61); s.append(int(a in F) if f == 15 else 0)
        elif c == 0x86: s.pop(); s.pop(); f = s.pop(); assert f == 59; s.append(0)
        elif c == 0x95: y = s.pop(); s.append(int(s.pop() == y))
        elif c == 0x96: y = s.pop(); s.append(int(s.pop() != y))
        elif c == 0x94: y = s.pop(); s.append(int(s.pop() > y))
        elif c == 0x98: y = s.pop(); s.append(int(s.pop() and y))
        elif c == 0xb9: s.append(0)
        elif c == 0xba: s.append(-99)
        else: raise SystemExit(f'unknown op {c:02x} in {h}')
def cmd(x): k, a = x[:-1].split('('); return k, a.split(',') if a else []
def menu(g, F, answer, path=()):
    S = D['groups'][str(g)]; st = 0; L = {}; pick = None
    while True:
        s = S[str(st)]; assert not s['exit'] and not s['while']
        for x in s['entry']:
            k, a = cmd(x); v = [ev(h, F, pick, 0) for h in a]
            if k == '1:20': L = {}
            elif k == '1:19': assert v[0] not in L; L[v[0]] = T[str(v[1])]
            elif k == '5:19':
                if v[0]: assert v[1] not in L; L[v[1]] = T[str(v[2])]
            elif k == '1:10': pick = answer(path, dict(L), F)
            elif k == '1:11': (F.add if v[1] else F.discard)(v[0])
            elif k == '1:110': pass
            elif k.startswith('6:'): menu(int(k[2:]), F, answer, path + (L[pick],))
            else: raise SystemExit('unknown command ' + k)
        c = next(c for c in s['cond'] if ev(c['eval'], F, pick, 0)); assert not c['sub']
        if c['to'] is None or c['pass']: assert c['pass'] == ['7:-1(8200000000A1)']; return
        st = c['to']
top = 2147483500; seen = {}; names = [r['cls'] for r in R]
def walk(todo):
    """todo: list of menu lines to choose, one after the other; '离开' when done"""
    q = list(todo)
    def answer(path, L, F):
        seen[path] = list(L.values())
        if not q or q[0] == '离开': q and q.pop(0); return 99
        k = next((k for k, t in L.items() if t.split('：')[0] == q[0]), None); assert k, (q[0], L); q.pop(0); return k
    return answer
def go(*todo, F): menu(top, F, walk(todo)); return F
for label, f in (('引导书', 63500), ('路线', 63501), ('防具', 63502), ('武器', 63503), ('已拿到的物品', 63504), ('没拿到引导书的职业', 63505)):
    assert go(label, F=set()) == {f} and go(label, label, F=set()) == set() and go(label, F={f}) == set()
go('选择职业', F=set()); kinds = [t for t in seen[('选择职业',)] if not t.startswith('全部') and t != '离开']; got = []
for k in kinds:
    go('选择职业', k, F=set())
    for t in seen[('选择职业', k)][:-1]:
        c = names.index(t.split('：')[0]); got.append(c); assert t.endswith('：显示'); F = go('选择职业', k, names[c], F=set()); assert F == {63510 + c}, (t, F)
        go('选择职业', k, F=F); assert seen[('选择职业', k)].count(names[c] + '：隐藏') == 1
assert sorted(got) == list(range(27)); every = set(range(63510, 63537)); assert go('选择职业', '全部职业隐藏', F=set()) == every and go('选择职业', '全部职业显示', F=set(every)) == set()
go(F=set()); go('选择职业', F=set()); assert all(len(v) <= 12 for v in seen.values())
print('menu:   every line changes exactly its own switch, and returns'); [print('  ', ' > '.join(('地图标记',) + p), '|', ' / '.join(v)) for p, v in seen.items()]
# the only changes in the Convergence's own grace menu
o = {k[3:]: D[k] for k in D if k.startswith('old')}; m = {k[4:]: D[k] for k in D if k.startswith('main')}; print('grace menu: added', [(k, [x for x in m[k]['entry'] if x not in o.get(k, {'entry': []})['entry']], [(c['eval'], c['to']) for c in m[k]['cond'] if c not in o.get(k, {'cond': []})['cond']]) for k in m])
line = [x for x in m['2']['entry'] if x not in o['2']['entry']]; assert m['2']['entry'][:-1] == o['2']['entry'] and len(line) == 1
v = [ev(h, set(), None, 0) for h in cmd(line[0])[1]]; assert v[0] == 15 and T[str(v[1])] == '地图标记'; print('grace menu: our line comes right after', m['2']['entry'][-2])
# --- markers: which rows show for a given save
rows = P['rows']; G = lambda r, k: r.get(k, 0)
def visible(F):
    V = collections.Counter(); spots = collections.defaultdict(list)
    for r in rows:
        if r['eventFlagId'] not in F: continue
        if not G(r, 'textId1'): V['stroke'] += 1; continue
        t = [j for j in range(1, 9) if G(r, f'textId{j}') and (not G(r, f'textEnableFlagId{j}') or r[f'textEnableFlagId{j}'] in F) and not any(G(r, f'text{n}{j}') in F for n in ('DisableFlagId', 'DisableFlag2Id') if G(r, f'text{n}{j}'))]
        if t: k = KINDS[(r['eventFlagId'] - 63550) % 9]; V[k] += 1; spots[r['textId1'], json.dumps([G(r, x) for x in ('areaNo', 'gridXNo', 'gridZNo', 'posX', 'posZ', 'dispMask00', 'dispMask01', 'dispMask02')])].append(k)
    assert all(len(v) == 1 for v in spots.values()), 'two icons on one spot'; return V
def state(*base):
    F = set(base)
    for c in range(27): run(D['events'][str(63900 + c)], F)
    return F
allpick = {f for r in R for it in r['items'] for f in it['flags']}; guides = {f for r in R for f in r['flags']}; g0 = R[1]['flags'][0]
for name, base in (('new save', []), ('one guide', [g0]), ('one guide, its items taken', [g0, *(f for it in R[1]['items'] for f in it['flags'])]), ('same, taken hidden', [63504, g0, *(f for it in R[1]['items'] for f in it['flags'])]), ('show all classes', [63505]), ('all guides', guides), ('all guides, only route', [*guides, 63500, 63502, 63503]), ('everything taken', [*guides, *allpick]), ('everything hidden', [*guides, *every])): print(f'  {name:28}', dict(visible(state(*base))))
