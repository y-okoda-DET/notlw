"""書き出した pck の中で、中身がまったく同じファイルを1つにまとめる（2026-12-28、試作381）。
人物の画像は glb ごとに同じ物が取り出され、本体の pck に約80MB の重なりがあった。目次の行き先（offset）だけを同じ所に向けるので、
ゲームから見えるファイルの名前・大きさ・中身は変わらない。画質は落ちない。
  python3 blender/dedupe_pck.py <pck> [<pck> …]     その場で書き直し、1つずつ中身を照らしてから置き換える"""
import sys, os, struct, hashlib

def head(f):
    magic, ver, *_ = struct.unpack('<5I', f.read(20))
    if magic != 0x43504447 or ver != 2: raise SystemExit('PCK_FAIL: 形式が違う（Godot 4 の pck v2 だけ）')
    flags, base = struct.unpack('<IQ', f.read(12)); f.read(64)
    if flags & 1: raise SystemExit('PCK_FAIL: 目次が暗号化されている')
    n, = struct.unpack('<I', f.read(4)); ents = []
    for _ in range(n):
        k, = struct.unpack('<I', f.read(4)); name = f.read(k); at = f.tell()
        off, size = struct.unpack('<QQ', f.read(16)); md5 = f.read(16); f.read(4)
        ents.append([name, at, off, size, md5])
    return base, ents

def dedupe(p):
    was = os.path.getsize(p); tmp = p + '.tmp'
    with open(p, 'rb') as f, open(tmp, 'wb') as o:
        base, ents = head(f); f.seek(0); o.write(f.read(base)); seen = {}
        for name, at, off, size, md5 in ents:
            f.seek(base + off); data = f.read(size); key = (hashlib.sha256(data).digest(), size)
            if key not in seen:
                o.write(b'\0' * (-o.tell() % 32)); seen[key] = o.tell() - base; o.write(data)
            end = o.tell(); o.seek(at); o.write(struct.pack('<Q', seen[key])); o.seek(end)
    with open(p, 'rb') as f, open(tmp, 'rb') as g:   # every name still gives the same bytes
        b1, e1 = head(f); b2, e2 = head(g)
        assert [(e[0], e[3], e[4]) for e in e1] == [(e[0], e[3], e[4]) for e in e2]
        for a, b in zip(e1, e2):
            f.seek(b1 + a[2]); g.seek(b2 + b[2])
            if f.read(a[3]) != g.read(b[3]): raise SystemExit('PCK_FAIL: %s の中身が違う' % a[0])
    os.replace(tmp, p)
    print('PCK_OK %s %.1f -> %.1f MB（%d 個のうち %d 個の中身）' % (os.path.basename(p), was / 1e6, os.path.getsize(p) / 1e6, len(ents), len(seen)))

for p in sys.argv[1:]: dedupe(p)
