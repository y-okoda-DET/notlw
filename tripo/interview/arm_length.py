"""澪（証言の部屋）の腕の長さを、人の割合に直す（2027-01-01、ユーザー「斜めと正面からの腕、人体の構造上変」）。
   python3 tripo/interview/arm_length.py 元.glb 出力.glb [上腕の長さ=0.275] [前腕の長さ=0.235]
体は実物大なのに上腕が23.4cmしかなく（人は27〜28cm）、膝に手を置くと腕が伸び切って、ひじの無い管に見えていた。
骨と布を一緒に、肩から先へ伸ばす。sweater_folds.py → sleeve_smooth.py → これ、の順に1回だけかける。"""
import json, struct, sys
import numpy as np
src, out = sys.argv[1:3]; UP = float(sys.argv[3]) if len(sys.argv) > 3 else .275; FO = float(sys.argv[4]) if len(sys.argv) > 4 else .235
d = bytearray(open(src, 'rb').read()); n = struct.unpack('<I', d[12:16])[0]; j = json.loads(d[20:20 + n]); base = 28 + n
def acc(i):
    a = j['accessors'][i]; v = j['bufferViews'][a['bufferView']]; c = {'SCALAR': 1, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16, 'VEC2': 2}[a['type']]
    return np.frombuffer(d, {5126: np.float32, 5123: np.uint16, 5125: np.uint32, 5121: np.uint8}[a['componentType']], a['count'] * c, base + v.get('byteOffset', 0) + a.get('byteOffset', 0)).reshape(-1, c)
sk = j['skins'][0]; IBr = acc(sk['inverseBindMatrices']); IB = IBr.reshape(-1, 4, 4).transpose(0, 2, 1).astype(float); nm = [j['nodes'][b]['name'] for b in sk['joints']]; B = np.linalg.inv(IB); ix = {x: i for i, x in enumerate(nm)}
seg = {}
for s in ('_l', '_r'):
    a, e, h = (B[ix[k + s]][:3, 3].copy() for k in ('upperarm', 'lowerarm', 'hand'))
    l1, l2 = np.linalg.norm(e - a), np.linalg.norm(h - e); u, f = (e - a) / l1, (h - e) / l2; seg[s] = (a, e, u, f, l1, l2, UP / l1, FO / l2); print(s, '上腕 %.3f→%.3f 前腕 %.3f→%.3f' % (l1, UP, l2, FO))
def shift(s, kind, X):   # 骨ごとの、布の動き
    a, e, u, f, l1, l2, k1, k2 = seg[s]
    if kind == 'up': return np.clip((X - a) @ u, 0, l1)[:, None] * (k1 - 1) * u
    D = np.tile((k1 - 1) * l1 * u, (len(X), 1))
    if kind == 'hand': return D + (k2 - 1) * l2 * f
    return D + np.clip((X - e) @ f, 0, l2)[:, None] * (k2 - 1) * f
def kind(b):
    s = b[-2:]
    if s not in seg: return None
    if b.startswith('upperarm'): return s, 'up'
    if b.startswith('lowerarm'): return s, 'fo'
    return (s, 'hand') if b.split('_')[0] in ('hand', 'index', 'middle', 'ring', 'pinky', 'thumb') else None
done = set()
for m in j['meshes']:
    for q in m['primitives']:
        A = q['attributes']
        if 'JOINTS_0' not in A or A['POSITION'] in done: continue
        done.add(A['POSITION']); P = acc(A['POSITION']); X = P.astype(float); J = acc(A['JOINTS_0']).astype(int); W = acc(A['WEIGHTS_0']).astype(float); W /= W.sum(1, keepdims=True); D = np.zeros_like(X)
        for b, i in ix.items():
            k = kind(b)
            if k is None: continue
            w = (W * (J == i)).sum(1); r = w > 0
            if r.any(): D[r] += w[r, None] * shift(*k, X[r])
        P[:] = X + D; ac = j['accessors'][A['POSITION']]; ac['min'] = P.min(0).tolist(); ac['max'] = P.max(0).tolist()
for b, i in ix.items():
    k = kind(b)
    if k is None or k[1] == 'up': continue
    M = B[i].copy(); M[:3, 3] += shift(k[0], k[1], B[i][:3, 3][None])[0]; IBr[i] = np.linalg.inv(M).T.ravel()
done = set()
for s in seg:
    for b, k in (('lowerarm' + s, seg[s][6]), ('hand' + s, seg[s][7])):
        i = sk['joints'][ix[b]]; nd = j['nodes'][i]; nd['translation'] = [x * k for x in nd['translation']]
        for an in j['animations']:
            for c in an['channels']:
                if c['target']['node'] == i and c['target']['path'] == 'translation':
                    o = an['samplers'][c['sampler']]['output']
                    if (o, b) not in done: done.add((o, b)); acc(o)[:] *= k
js = json.dumps(j, separators=(',', ':'), ensure_ascii=False).encode(); js += b' ' * (-len(js) % 4); body = bytes(d[20 + n:])
open(out, 'wb').write(struct.pack('<4sIIII', b'glTF', 2, 20 + len(js) + len(body), len(js), 0x4E4F534A) + js + body)
