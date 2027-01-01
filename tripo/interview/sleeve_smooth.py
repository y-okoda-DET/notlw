"""澪（証言の部屋）のセーターの袖の、ひじの上の段とちぎれた小さな面をならす（2027-01-01、ユーザー「証言3の澪の服、腕部分がたついてない？」）。
   python3 tripo/interview/sleeve_smooth.py tripo/interview/mio_rig.glb [出力.glb]
膝に手を置いた形（lap）で、袖を腕の軸のまわりの「高さ・角度・太さ」に開き、太さをならして戻す。袖に混ざっていた胸と背中の骨の重み（体をひねると段になる）は、上腕の骨へ移す。肩から上・袖口・胴は動かさない。"""
import json, struct, sys
import numpy as np
from scipy.ndimage import gaussian_filter, gaussian_filter1d
p = sys.argv[1]; out = sys.argv[2] if len(sys.argv) > 2 else p
d = bytearray(open(p, 'rb').read()); n = struct.unpack('<I', d[12:16])[0]; j = json.loads(d[20:20 + n]); base = 28 + n
def acc(i):
    a = j['accessors'][i]; v = j['bufferViews'][a['bufferView']]; c = {'SCALAR': 1, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16, 'VEC2': 2}[a['type']]
    return np.frombuffer(d, {5126: np.float32, 5123: np.uint16, 5125: np.uint32, 5121: np.uint8}[a['componentType']], a['count'] * c, base + v.get('byteOffset', 0) + a.get('byteOffset', 0)).reshape(-1, c)
q = j['meshes'][0]['primitives'][0]; A = q['attributes']
P, N, J, W, T = acc(A['POSITION']), acc(A['NORMAL']), acc(A['JOINTS_0']).astype(int), acc(A['WEIGHTS_0']).astype(float), acc(q['indices']).reshape(-1, 3).astype(int)
W = W / W.sum(1, keepdims=True); sk = j['skins'][0]; IB = acc(sk['inverseBindMatrices']).reshape(-1, 4, 4).transpose(0, 2, 1); nm = [j['nodes'][b]['name'] for b in sk['joints']]
nd = [dict(x) for x in j['nodes']]; an = [a for a in j['animations'] if a['name'] == 'lap'][0]
for c in an['channels']: nd[c['target']['node']][c['target']['path']] = acc(an['samplers'][c['sampler']]['output'])[0].tolist()
G = {}
def walk(i, pm):
    o = nd[i]; x, y, z, w = o.get('rotation', [0, 0, 0, 1]); m = np.eye(4)
    m[:3, :3] = np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)], [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]]) * np.array(o.get('scale', [1, 1, 1])); m[:3, 3] = o.get('translation', [0, 0, 0])
    G[i] = pm @ m
    for c in o.get('children', []): walk(c, G[i])
for r in j['scenes'][0]['nodes']: walk(r, np.eye(4))
S = np.array([G[b] @ IB[k] for k, b in enumerate(sk['joints'])]); M = np.einsum('nk,nkij->nij', W, S[J])
Y = np.einsum('nij,nj->ni', M, np.c_[P, np.ones(len(P))])[:, :3]; Y0 = Y.copy()
TOP, CUFF = .735, .365   # 高さ（m）。ここより上と下は動かさない
smooth = lambda t: np.clip(t, 0, 1) ** 2 * (3 - 2 * np.clip(t, 0, 1))
moved = np.zeros(len(P), bool); J1, W1 = J.copy(), W.copy()
for side in ('_l', '_r'):
    arm = [i for i, b in enumerate(nm) if b.endswith(side) and ('arm' in b or 'hand' in b)]
    a = (W * np.isin(J, arm)).sum(1); I = np.where((a > .42) & (Y[:, 1] < TOP + .03) & (Y[:, 1] > CUFF - .03))[0]
    V = Y[I]; h = V[:, 1]; hs = np.arange(CUFF - .03, TOP + .035, .004)
    # 軸：高さごとの、外側の点の真ん中（前後左右の端の中点）
    ax = np.array([[np.percentile(V[abs(h - y) < .008][:, c], [3, 97]).mean() for c in (0, 2)] for y in hs]); ax = gaussian_filter1d(ax, 5, axis=0, mode='nearest')
    cx, cz = np.interp(h, hs, ax[:, 0]), np.interp(h, hs, ax[:, 1]); dx, dz = V[:, 0] - cx, V[:, 2] - cz; r = np.hypot(dx, dz); th = np.arctan2(dz, dx)
    nt = 72; ti = (th + np.pi) / (2 * np.pi) * nt; hi = (h - hs[0]) / .004
    R = np.zeros((len(hs), nt)); K = np.zeros_like(R)
    top = {}
    for a_, b_, rr in zip(np.clip(np.round(hi).astype(int), 0, len(hs) - 1), np.round(ti).astype(int) % nt, r): top.setdefault((a_, b_), []).append(rr)
    for (a_, b_), v in top.items(): R[a_, b_] = np.percentile(v, 75); K[a_, b_] = 1
    md = ('nearest', 'wrap'); sg = (8.0, 2.5)   # 3.2 cm、12度
    f = gaussian_filter(R * K, sg, mode=md) / np.maximum(gaussian_filter(K, sg, mode=md), 1e-6)
    from scipy.ndimage import map_coordinates
    fp = np.c_[f, f[:, :1]]; r1 = map_coordinates(fp, [hi, ti], order=1, mode='nearest')
    res = np.clip(r - r1, -.003, .003) * .25   # 布の小さな起伏は4分の1だけ残す
    k = smooth((TOP - h) / .05) * smooth((h - CUFF) / .03) * smooth((a[I] - .42) / .15); nr = r * (1 - k) + (r1 + res) * k; g = nr / np.maximum(r, 1e-6)
    Y[I, 0] = cx + dx * g; Y[I, 2] = cz + dz * g; moved[I[k > 0]] = True
    ua = nm.index('upperarm' + side); t = (smooth((.70 - h) / .07) * smooth((a[I] - .42) / .15))[:, None]; oth = ~np.isin(J1[I], arm) & (W1[I] > 0)
    give = (W1[I] * oth * t); W1[I] -= give; gs = give.sum(1)
    for i, gg in zip(I, gs):
        if gg <= 0: continue
        s_ = np.where((J1[i] == ua) & (W1[i] > 0))[0]; s_ = s_[0] if len(s_) else int(np.argmin(W1[i]))
        if J1[i, s_] != ua: J1[i, s_] = ua
        W1[i, s_] += gg
    print(side, 'ならした点 %d、動き 中央 %.1f mm 最大 %.1f mm' % ((k > 0).sum(), *(np.percentile(abs(nr - r)[k > 0], [50, 100]) * 1000)))
# 裾：めくれて下へ出た小さな切れ端を、裾の線までもどす（腕のほかの点だけ）
arms = [i for i, b in enumerate(nm) if 'arm' in b or 'hand' in b]; tr = (W * np.isin(J, arms)).sum(1) < .3; HEM = .385
low = tr & (Y[:, 1] < HEM) & (Y[:, 1] > .36); Y[low, 1] = HEM + (Y[low, 1] - HEM) * .15; moved |= low; print('裾へもどした点', low.sum())
# 面の向きを付け直し、元の形（骨を動かす前）へ戻す
u, inv = np.unique(np.round(Y0, 4), axis=0, return_inverse=True); inv = inv.ravel(); fn = np.cross(Y[T[:, 1]] - Y[T[:, 0]], Y[T[:, 2]] - Y[T[:, 0]]); vn = np.zeros((len(u), 3))
for c in range(3): np.add.at(vn, inv[T[:, c]], fn)
vn = vn[inv]; old = np.einsum('nij,nj->ni', M[:, :3, :3], N); vn /= np.maximum(np.linalg.norm(vn, axis=1), 1e-12)[:, None]
bad = np.einsum('ni,ni->n', vn, old) < 0; print('向きが逆になった点 %d' % (bad & moved).sum())
W1 /= W1.sum(1, keepdims=True); M = np.einsum('nk,nkij->nij', W1, S[J1]); Mi = np.linalg.inv(M); P[moved] = np.einsum('nij,nj->ni', Mi, np.c_[Y, np.ones(len(Y))])[moved][:, :3]
nn = np.einsum('nij,nj->ni', Mi[:, :3, :3], vn); nn /= np.maximum(np.linalg.norm(nn, axis=1), 1e-12)[:, None]; N[moved & ~bad] = nn[moved & ~bad]
RJ, RW = acc(A['JOINTS_0']), acc(A['WEIGHTS_0']); RJ[moved] = J1[moved]; RW[moved] = W1[moved] if RW.dtype == np.float32 else np.round(W1[moved] * np.iinfo(RW.dtype).max)
# POSITION の範囲
ac = j['accessors'][A['POSITION']]
if (P.min(0) < np.array(ac['min']) - 1e-6).any() or (P.max(0) > np.array(ac['max']) + 1e-6).any(): print('範囲の外に出た点あり')
open(out, 'wb').write(d)
