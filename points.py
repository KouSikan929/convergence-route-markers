"""Turn routes.json into map point rows + texts.  usage: points.py <routes.json> <icons.json> <native.json> <out.json>

Every marker is two rows on one spot: the plain icon, whose texts are switched off by the item's pickup flag, and the icon with the
green tick, whose texts are switched on by it (the game hides an icon without text). Which rows may show at all is decided by the
flags of menu.py, i.e. by the 地图标记 menu at graces and by the class guides already found."""
import json, sys, os, math, collections
from menu import out
sys.stdout.reconfigure(encoding='utf-8')
R = json.load(open(sys.argv[1], encoding='utf-8')); IC = json.load(open(sys.argv[2])); NATIVE = {tuple(x) for x in json.load(open(sys.argv[3]))}
MASK = {'S': 'dispMask00', 'U': 'dispMask01', 'D': 'dispMask02'}
NUM = ' ①②③④⑤'; ROW0 = 70100000   # ids around 990000000 are ignored by the game; keep inside the range the game uses itself
STEP, CLEAR = 130, 44   # metres: length of one route stroke, distance kept between icons
rows, texts = [], {}; nrow, ntext = collections.Counter(), collections.Counter()
GOT = ROW0 + 90000; texts[GOT] = '<font color="#2ecc40">已拿到</font>'

# keep every icon clear of graces, the mod's own map points and our other icons: nearest free place, at most 120 m away
taken = collections.defaultdict(list)
for l, x, z in json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'obstacles.json'))): taken[l].append((x, z))
TRY = [(0, 0)] + [(d * math.sin(a * math.pi / 8), d * math.cos(a * math.pi / 8)) for d in range(15, 121, 15) for a in range(16)]
shift = []
def place(layer, world):
    near = [p for p in taken[layer] if math.dist(p, world[1:]) < 170]
    room = lambda o: min([math.dist(p, (world[1] + o[0], world[2] + o[1])) for p in near] + [999])
    off = next((o for o in TRY if room(o) >= CLEAR), None) or max(TRY, key=room)
    taken[layer].append((world[1] + off[0], world[2] + off[1])); shift.append(math.hypot(*off)); return off
for r in R:             # guides and route stops get the best places
    for q in r['guide']: q['off'] = place(q['layer'], q['world']); q['ghost'] = place('S', q['world']) if q['layer'] == 'U' else None
    for k in r['line']:
        it = r['items'][k]; it['off'] = place(it['layer'], it['world']); it['ghost'] = place('S', it['world']) if it['layer'] == 'U' else None
for r in R:
    for it in r['items']:
        if 'off' not in it: it['off'] = place(it['layer'], it['world'])

def at(m, pos, world, off=(0, 0)):
    """native dungeon coordinates where the game's own points use that map, otherwise overworld tile + offset"""
    if pos and m[0] == 'm' and m[1:3] not in ('60', '61'):
        a, b, c = (int(x) for x in m[1:].split('_')[:3])
        if (a, b, c) in NATIVE or a == 12: return dict(areaNo=a, gridXNo=b, gridZNo=c, posX=pos[0] + off[0], posY=pos[1], posZ=pos[2] + off[1])
    a, x, z = world; x += off[0]; z += off[1]; gx, gz = round(x / 256), round(z / 256)
    return dict(areaNo=a, gridXNo=gx, gridZNo=gz, posX=x - gx * 256, posY=pos[1] if pos else 0, posZ=z - gz * 256)
for c, r in enumerate(R):
    head = f'<font color="{r["color"] if r["color"] != "#3a3a3a" else "#a0a0a0"}">【{r["cls"]}】</font>'
    def text(s):
        i = ROW0 + c * 1000 + ntext[c]; ntext[c] += 1; texts[i] = s; return i
    def put(flag, row):
        rows.append(dict(row, id=ROW0 + c * 1000 + nrow[c], eventFlagId=out(c, flag))); nrow[c] += 1
    def marker(kind, icon, t1, t2, flags, where):
        a, b = IC[c][icon], IC[c][icon + '_ok']; f = flags + [0, 0]
        put(kind, dict(iconId=a, altIconId=a, **{f'{n}{j}': v for j, t in ((1, t1), (2, t2)) for n, v in (('textId', t), ('textDisableFlagId', f[0]), ('textDisableFlag2Id', f[1]))}, **where))
        for on, off in ((f[0], 0), (f[1], f[0])):           # some items can be found in two places, either flag counts
            if on: put(kind + '_ok', dict(iconId=b, altIconId=b, **{f'{n}{j}': v for j, t in ((1, t1), (2, t2), (3, GOT)) for n, v in (('textId', t), ('textEnableFlagId', on), ('textDisableFlagId', off))}, **where))
    L = [r['items'][k] for k in r['line']]                  # route strokes between the stops, first so that the icons lie on top
    for a, b in zip(L, L[1:]):
        if a['world'][0] != b['world'][0]: continue
        oa, ob = a['ghost'] or a['off'], b['ghost'] or b['off']; ar = a['world'][0]
        x, z, X, Z = a['world'][1] + oa[0], a['world'][2] + oa[1], b['world'][1] + ob[0], b['world'][2] + ob[1]
        d = math.hypot(X - x, Z - z); m = round(d / STEP); ang = math.degrees(math.atan2(X - x, Z - z))    # clockwise from north
        for i in range(m):
            t = (i + .5) / m; ic = IC[c]['arrow' if m > 2 and i % 6 == min(3, m // 2) else 'dash']
            put('r', dict(iconId=ic, altIconId=ic, angle=ang, isEnableNoText=1, **{MASK['D' if ar == 61 else 'S']: 1}, **at('place', None, (ar, x + (X - x) * t, z + (Z - z) * t))))
    for k, it in enumerate(r['items']):
        key = 'r%d' % it['stage'] if it['type'] == 'r' else it['type']
        head2 = head + {'r': f'路线{NUM[it["stage"]]} ', 'a': '防具 ', 'w': '武器 '}[it['type']] + it['name']; t2 = text(it['note'] or it['place'])
        marker(it['type'], key, text(head2), t2, it['flags'], {MASK[it['layer']]: 1, **at(it['map'], it['pos'], it['world'], it['off'])})
        if it['layer'] == 'U' and k in r['line']:           # the same stop, shown on the surface map too
            marker(it['type'], key, text(head2 + '（在地下地图）'), t2, it['flags'], dict(dispMask00=1, **at('place', None, it['world'], it['ghost'])))
    for q in r['guide']:                                    # the guide itself: on the map from the start
        t2 = text(q['place']); marker('g', 'g', text(head + '引导书'), t2, [q['flag']], {MASK[q['layer']]: 1, **at(q['map'], q['pos'], q['world'], q['off'])})
        if q['layer'] == 'U': marker('g', 'g', text(head + '引导书（在地下地图）'), t2, [q['flag']], dict(dispMask00=1, **at('place', None, q['world'], q['ghost'])))
if len(sys.argv) > 5:      # test points in the sea west of Limgrave, each written in a different way
    texts[ROW0 + 90001] = '诊断 B：新文字'
    D = IC[-1]
    for k, (rid, icon, txt) in enumerate(((ROW0 + 91001, 499, 100000), (ROW0 + 91002, 499, ROW0 + 90001), (990000001, 499, 100000), (ROW0 + 91004, IC[0]['a'], 100000), (ROW0 + 91005, D['tint'], 100000), (ROW0 + 91006, D['plain'], 100000))):
        rows.append(dict(id=rid, eventFlagId=6001, iconId=icon, altIconId=icon, textId1=txt, dispMask00=1, **at('place', None, (60, 9100 + 235 * k, 8750))))
for q in rows: q.update(bgmPlaceType=999, selectMinZoomStep=1)
json.dump(dict(rows=rows, texts=texts), open(sys.argv[4], 'w', encoding='utf-8'), ensure_ascii=False)
print('rows', len(rows), 'strokes', sum(1 for q in rows if q.get('isEnableNoText')), 'texts', len(texts), 'max per class', max(nrow.values()), 'moved aside', sum(v > 0 for v in shift), 'of', len(shift), 'mean', round(sum(shift) / len(shift)), 'max', max(shift))
print('no pickup flag:', [(r['cls'], i['name']) for r in R for i in r['items'] if not i['flags']])
assert max(nrow.values()) < 1000 and max(ntext.values()) < 1000 and len({q['id'] for q in rows}) == len(rows)
