"""澪（証言の部屋）のセーターの、折り重なった小さな面をならす（肩と袖。光の帯が当たると裂け目に見えた）。
   python3 tripo/interview/sweater_folds.py tripo/interview/mio_rig.glb
となりの面と 78度より深く折れている所と、そのまわりの点だけを、となりの点の平均へ寄せ、面の向きを付け直す。えり・首は動かさない。"""
import json, struct, sys
import numpy as np
from collections import defaultdict
p = sys.argv[1]; d = bytearray(open(p, 'rb').read()); n = struct.unpack('<I', d[12:16])[0]; j = json.loads(d[20:20 + n]); base = 28 + n
def acc(i):
    a = j['accessors'][i]; v = j['bufferViews'][a['bufferView']]; c = {'SCALAR': 1, 'VEC3': 3}[a['type']]
    return np.frombuffer(d, {5126: np.float32, 5123: np.uint16, 5125: np.uint32}[a['componentType']], a['count'] * c, base + v.get('byteOffset', 0) + a.get('byteOffset', 0)).reshape(-1, c)
q = j['meshes'][0]['primitives'][0]; P = acc(q['attributes']['POSITION']); N = acc(q['attributes']['NORMAL']); T = acc(q['indices']).reshape(-1, 3).astype(int)
u, inv = np.unique(np.round(P, 4), axis=0, return_inverse=True); inv = inv.ravel(); F = inv[T]; F = F[(F[:, 0] != F[:, 1]) & (F[:, 1] != F[:, 2]) & (F[:, 0] != F[:, 2])]
# 小さく開いた口（えり・袖口・すそのような大きな縁は別）は、向かい合う点を同じ点にして閉じる
def openloops(F):
    c = defaultdict(int)
    for f in F:
        for a, b in ((0, 1), (1, 2), (2, 0)): c[tuple(sorted((f[a], f[b])))] += 1
    g = defaultdict(set)
    for (a, b), k in c.items():
        if k == 1: g[a].add(b); g[b].add(a)
    out = []; seen = set()
    for v in g:
        if v in seen: continue
        st = [v]; L = []; seen.add(v)
        while st:
            x = st.pop(); L.append(x)
            for w in g[x]:
                if w not in seen: seen.add(w); st.append(w)
        out.append((L, g))
    return out
closed = 0
for rnd in range(3):
    m = np.arange(len(u))
    op = np.array([v for L, g in openloops(F) for v in L if not (u[v][1] > .78 and abs(u[v][0]) < .085)]); g = openloops(F)[0][1]   # 離れた縁どうしも、5 mm より近ければ同じ点に
    used = set()
    for v in op:
        if v in used: continue
        dd = np.linalg.norm(u[op] - u[v], axis=1)
        for i in np.argsort(dd)[1:8]:
            w = op[i]
            if dd[i] > .005: break
            if w not in used and w != v and w not in g[v]: used |= {v, w}; m[w] = v; u[v] = (u[v] + u[w]) / 2; break
    inv = m[inv]; F = m[F]; F = F[(F[:, 0] != F[:, 1]) & (F[:, 1] != F[:, 2]) & (F[:, 0] != F[:, 2])]; m = np.arange(len(u))
    for L, g in openloops(F):
        if np.ptp(u[L], axis=0).max() > .16 or (u[L][:, 1].max() > .80 and abs(u[L][:, 0]).min() < .06): continue
        closed += 1; left = set(L)
        for v in L:
            if v not in left: continue
            near = {v} | g[v]; o = [w for w in left if w not in near] or [w for w in left if w != v]
            if not o: continue
            w = min(o, key=lambda w: np.linalg.norm(u[w] - u[v])); left -= {v, w}; m[w] = v; u[v] = (u[v] + u[w]) / 2
    inv = m[inv]; F = m[F]; F = F[(F[:, 0] != F[:, 1]) & (F[:, 1] != F[:, 2]) & (F[:, 0] != F[:, 2])]
print('閉じた小さな口 %d（のべ）' % closed)
E = defaultdict(list)
for i, f in enumerate(F):
    for a, b in ((0, 1), (1, 2), (2, 0)): E[tuple(sorted((f[a], f[b])))].append(i)
nb = defaultdict(set)
for a, b in E: nb[a].add(b); nb[b].add(a)
edge = {v for e, k in E.items() if len(k) == 1 for v in e}
fixed = lambda v: v in edge or (u[v][1] > .78 and abs(u[v][0]) < .085)
def normals():
    fn = np.cross(u[F[:, 1]] - u[F[:, 0]], u[F[:, 2]] - u[F[:, 0]]); vn = np.zeros_like(u)
    for k in range(3): np.add.at(vn, F[:, k], fn)
    return fn / np.maximum(np.linalg.norm(fn, axis=1), 1e-12)[:, None], vn / np.maximum(np.linalg.norm(vn, axis=1), 1e-12)[:, None]
fu, _ = normals(); folds = lambda: sum(1 for k in E.values() if len(k) == 2 and fu[k[0]] @ fu[k[1]] < .2)
n0 = folds(); s = {v for e, k in E.items() if len(k) == 2 and fu[k[0]] @ fu[k[1]] < .35 for v in e}
for _ in range(3): s |= {w for v in s for w in nb[v]}
mv = [v for v in s if not fixed(v)]; u0 = u.copy()
for _ in range(25):
    w = u.copy()
    for v in mv: w[v] = u[v] * .4 + .6 * u[list(nb[v])].mean(0)
    u = w
fu, vn = normals(); hit = np.isin(inv, list(s))
P[np.isin(inv, mv)] = u[inv][np.isin(inv, mv)]; N[hit] = vn[inv][hit]
dl = np.linalg.norm(u - u0, axis=1)[mv] * 1000
print('折れ %d → %d か所、動かした点 %d、動き 中央 %.1f mm 最大 %.1f mm、開いた縁の点 %d' % (n0, folds(), len(mv), np.median(dl), dl.max(), len(edge)))
open(p, 'wb').write(d)
