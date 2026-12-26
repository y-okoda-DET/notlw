"""聞き手（証言の部屋）の両肩の角をならす（2026-12-27、ユーザー「この出っ張り滑らかにしましょう。反対側の肩も」）。
   python3 tripo/interview/shoulder_smooth.py tripo/interview/kikite_rig.glb [--show 図.png]
角は、腕を前へ出した形で、胴の骨だけで動く面と腕の骨だけで動く面が、肩の上の一列で切り替わる所に出ていた。
肩のまわりの重みを、となりの点へなだらかに配り直す。えり・首・背中・ひじは動かさない。"""
import json, struct, sys
import numpy as np
from scipy.sparse import coo_matrix, diags
p = sys.argv[1]; d = bytearray(open(p, 'rb').read()); n = struct.unpack('<I', d[12:16])[0]; j = json.loads(d[20:20 + n]); base = 28 + n
def acc(i):
    a = j['accessors'][i]; v = j['bufferViews'][a['bufferView']]; c = {'SCALAR': 1, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16, 'VEC2': 2}[a['type']]
    return np.frombuffer(d, {5126: np.float32, 5123: np.uint16, 5125: np.uint32, 5121: np.uint8}[a['componentType']], a['count'] * c, base + v.get('byteOffset', 0) + a.get('byteOffset', 0)).reshape(-1, c)
q = [m for m in j['meshes'] if m['name'] == 'Mesh_0'][0]['primitives'][0]; A = q['attributes']
P, N, J, W, T = acc(A['POSITION']), acc(A['NORMAL']), acc(A['JOINTS_0']), acc(A['WEIGHTS_0']), acc(q['indices']).reshape(-1, 3).astype(int)
sk = j['skins'][0]; nb = len(sk['joints']); IB = acc(sk['inverseBindMatrices']).reshape(-1, 4, 4).transpose(0, 2, 1)
def mats(anim):
    nd = [dict(x) for x in j['nodes']]; an = [a for a in j['animations'] if a['name'] == anim][0]
    for c in an['channels']: nd[c['target']['node']][c['target']['path']] = acc(an['samplers'][c['sampler']]['output'])[0].tolist()
    G = {}
    def walk(i, pm):
        o = nd[i]; x, y, z, w = o.get('rotation', [0, 0, 0, 1]); m = np.eye(4)
        m[:3, :3] = np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)], [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]]) * np.array(o.get('scale', [1, 1, 1])); m[:3, 3] = o.get('translation', [0, 0, 0])
        G[i] = pm @ m
        for c in o.get('children', []): walk(c, G[i])
    for r in j['scenes'][0]['nodes']: walk(r, np.eye(4))
    return np.array([G[b] @ IB[k] for k, b in enumerate(sk['joints'])])
def pose(D, S, X): return np.einsum('nb,bij,nj->ni', D, S, np.c_[X, np.ones(len(X))])[:, :3]
u, first, inv = np.unique(np.round(P, 4), axis=0, return_index=True, return_inverse=True); inv = inv.ravel(); X = P[first].astype(float)
wt = W.astype(float); wt /= wt.sum(1, keepdims=True); D0 = np.zeros((len(u), nb))
for k in range(4): np.add.at(D0, (np.arange(len(u)), J[first, k]), wt[first, k])
F = inv[T]; e = np.r_[F[:, [0, 1]], F[:, [1, 2]], F[:, [2, 0]]]; e = e[e[:, 0] != e[:, 1]]; e = np.r_[e, e[:, ::-1]]
C = coo_matrix((np.ones(len(e)), (e[:, 0], e[:, 1])), shape=(len(u),) * 2).tocsr(); C.data[:] = 1; L = diags(1 / np.maximum(np.asarray(C.sum(1)).ravel(), 1)) @ C
S = mats('stroke'); Y = pose(D0, S, X)   # 机に手を置いた形で、効かせる所を決める
r = np.hypot((np.abs(Y[:, 0]) - .15) / .062, (Y[:, 1] - .735) / .085); k = np.clip(1.6 * (1 - r), 0, 1)[:, None]
D = D0.copy()
for _ in range(160): D = D * (1 - k) + (L @ D) * k
X1 = X.copy()
# 形そのものと面の向きは元のまま（形をならすと、縫い目の細い面が裏返って黒い点になった）。段は重みだけで消える
def top(Y): return [round(float(Y[(np.abs(Y[:, 0] - x) < .006), 1].max()), 4) for x in np.arange(-.20, .201, .01)]
if '--show' in sys.argv:
    import matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
    f, a = plt.subplots(2, 2, figsize=(18, 9))
    for i, an in enumerate(['seiza', 'stroke']):
        for c, (dd, xx) in enumerate([(D0, X), (D, X1)]):
            y = pose(dd, mats(an), xx); m = y[:, 1] > .6; a[i][c].scatter(y[m, 0], y[m, 1], s=2); a[i][c].set_aspect('equal'); a[i][c].grid()
    plt.tight_layout(); plt.savefig(sys.argv[sys.argv.index('--show') + 1], dpi=60)
g = np.argsort(-D, 1)[:, :4]; w4 = np.take_along_axis(D, g, 1); w4 /= w4.sum(1, keepdims=True)
ch = (k[:, 0] > 0)[inv]
J[ch] = g[inv][ch]; w = w4[inv][ch]; W[ch] = w if W.dtype == np.float32 else np.round(w * np.iinfo(W.dtype).max).astype(W.dtype)
print('直した点 %d' % ch.sum()); print('前', top(Y)); print('後', top(pose(D, S, X1)))
open(p, 'wb').write(d)
