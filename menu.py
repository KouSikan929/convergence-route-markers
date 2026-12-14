"""The 地图标记 menu at graces and the script that turns its switches into marker flags.
usage: menu.py <routes.json> <out.json>      (imported by points.py for the flag numbers)

Event flags 63500-63799 are unused by the game and the Convergence, and are stored in the save like the mod's own mount setting:
  63500-63504  hide books / route / armour / weapons / collected      63505  show classes whose guide was not found yet
  63510+c      hide class c                                           63550+9c+k  result, read by the map markers (see OUT)"""
import json, struct, sys
HIDE = dict(book=63500, route=63501, armour=63502, weapon=63503, got=63504); ALL = 63505; CLS = 63510; OUT0 = 63550
OUT = {k: i for i, k in enumerate(('v', 'r', 'r_ok', 'a', 'a_ok', 'w', 'w_ok', 'g', 'g_ok'))}
out = lambda c, k: OUT0 + 9 * c + OUT[k]
EVENT0 = 63900; TEXT0 = 13044000; GROUP0 = 2147483500; MAIN = 2147483616; ITEM = 15

# ---- talk script expressions (bytecode copied from the Convergence's own menus)
num = lambda v: b'\x82' + struct.pack('<i', v)
END = b'\xa1'; val = lambda v: (num(v) + END).hex()
FLAG = lambda f: b'\x4f' + num(f) + b'\x85'                                  # GetEventFlag(f)
TRUE = '41a1'; CALLED = 'b9ba96a1'; CLOSED = '7b82010000008200000000868201000000957a82000000008582000000009598820000000095a1'
PICK = lambda k: (b'\x57\x84' + num(k) + b'\x95' + END).hex(); LATER = '826700000084819a9999999999b93f94a1'

def menus(R):
    texts, groups = {}, {}
    def text(s):
        if s not in texts.values(): texts[TEXT0 + len(texts)] = s
        return next(i for i, t in texts.items() if t == s)
    def menu(gid, items):
        """items: ('flag', label, flag, word when off, word when on) | ('sub', label, group) | ('set', label, [flags], value)"""
        show = [[1, 20, []], [1, 110, []]]; S = {}; pick = []
        for k, it in enumerate(items, 1):
            if it[0] == 'flag':
                for on, word in ((0, it[3]), (1, it[4])):
                    show.append([5, 19, [(FLAG(it[2]) + num(on) + b'\x95' + END).hex(), val(k), val(text(f'{it[1]}：{word}')), val(-1)]])
                a = 10 * k; pick.append([PICK(k), a, []])
                S[a] = [[], [[(FLAG(it[2]) + END).hex(), a + 1, []], [TRUE, a + 2, []]]]
                for s, v in ((a + 1, 0), (a + 2, 1)): S[s] = [[[1, 11, [val(it[2]), val(v)]]], [[LATER, 0, []]]]
            else:
                show.append([1, 19, [val(k), val(text(it[1])), val(-1)]]); pick.append([PICK(k), 10 * k, []])
                S[10 * k] = [[[6, it[2], []]], [[CALLED, 0, []]]] if it[0] == 'sub' else [[[1, 11, [val(f), val(it[3])]] for f in it[2]], [[LATER, 0, []]]]
        show += [[1, 19, [val(99), val(15000460), val(-1)]], [1, 10, [val(1)]]]          # 离开; open the list
        S[0] = [show, [[CLOSED, 1, []]]]; S[1] = [[], pick + [[TRUE, 2, []]]]; S[2] = [[], [[TRUE, None, [[7, -1, [val(0)]]]]]]
        groups[gid] = dict(sorted(S.items()))
    sw = lambda label, f: ('flag', label, f, '显示', '隐藏')
    names = [r['cls'] for r in R]; kinds = (('战士类、调香师、囚犯', [*range(0, 7), 25, 26]), ('魔法类', range(7, 16)), ('祷告类', range(16, 25)))
    for n, (_, cs) in enumerate(kinds): menu(GROUP0 + 2 + n, [sw(names[c], CLS + c) for c in cs])
    every = [CLS + c for c in range(27)]
    menu(GROUP0 + 1, [('sub', k, GROUP0 + 2 + n) for n, (k, _) in enumerate(kinds)] + [('set', '全部职业显示', every, 0), ('set', '全部职业隐藏', every, 1)])
    menu(GROUP0, [sw('引导书', HIDE['book']), sw('路线', HIDE['route']), sw('防具', HIDE['armour']), sw('武器', HIDE['weapon']), sw('已拿到的物品', HIDE['got']),
                  ('flag', '没拿到引导书的职业', ALL, '隐藏', '显示'), ('sub', '选择职业', GROUP0 + 1)])
    return texts, groups, text('地图标记')

# ---- event script: one small looping event per class; a flag is written only when it has to change
def events(R):
    skip = lambda n, on, f: [1003, 1, struct.pack('<BBBxI', n, on, 0, f).hex()]
    jump = lambda n: [1000, 3, struct.pack('<Bxxx', n).hex()]
    put = lambda f, v: [2003, 66, struct.pack('<III', 0, f, v).hex()]
    def rule(o, forbid=(), need=(), any_of=()):
        tail = [skip(1, 1, o), put(o, 1), jump(2), skip(1, 0, o), put(o, 0)]             # [0:3] switch on, [3:5] switch off
        tests = [(1, f) for f in forbid] + [(0, f) for f in need]; n = len(tests) + (len(any_of) + 1 if any_of else 0); res = []
        for on, f in tests: res.append(skip(n - len(res) - 1 + 3, on, f))                # fails -> off
        for f in any_of: res.append(skip(n - len(res) - 1, 1, f))                        # one is enough -> on
        if any_of: res.append(jump(3))
        return res + tail
    ev = {}
    for c, r in enumerate(R):
        v = out(c, 'v'); I = rule(v, [CLS + c], any_of=[ALL] + r['flags'])
        for k, h in (('r', 'route'), ('a', 'armour'), ('w', 'weapon')):
            I += rule(out(c, k), [HIDE[h]], [v]) + rule(out(c, k + '_ok'), [HIDE['got']], [out(c, k)])
        I += rule(out(c, 'g'), [HIDE['book'], CLS + c]) + rule(out(c, 'g_ok'), [HIDE['got']], [out(c, 'g')])
        ev[EVENT0 + c] = I + [[1001, 0, struct.pack('<f', .5).hex()], [1000, 4, '01000000']]      # wait, restart
    return ev

if __name__ == '__main__':
    R = json.load(open(sys.argv[1], encoding='utf-8')); texts, groups, title = menus(R); ev = events(R)
    json.dump(dict(texts=texts, groups=groups, title=title, main=MAIN, item=ITEM, top=GROUP0, events=ev), open(sys.argv[2], 'w', encoding='utf-8'), ensure_ascii=False)
    print('menus', len(groups), 'texts', len(texts), 'events', len(ev), 'instructions', sum(map(len, ev.values())))
