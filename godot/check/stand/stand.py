#!/usr/bin/env python3
"""stand.sh のログをまとめる：同じ所・同じ具合いは1行に。python3 godot/check/stand/stand.py <log> [--all]
足もと gap：いちばん低い骨と、その下の面との差（m）。立っていれば 0〜0.03 ほど。浮き 0.06 から、沈み -0.03 からを出す。"""
import re, sys, collections
R = re.compile(r'^STAND (\S+) (\S+) (\S*) (\S+) (\S+) (\S+) (\S+) gap=(\S+?)\((.*?)\) far=(\S+) seen=(\d) hit=(.*?) near=(.*?) with=(.*)$')
G = collections.OrderedDict(); ctx = ''; n = 0
for l in open(sys.argv[1], errors='replace'):
    if l.startswith('SAY '): ctx = l[4:].strip()[:46]
    m = R.match(l.rstrip('\n'))
    if not m: continue
    n += 1
    t, ch, tm, who, x, y, z, gap, on, far, seen, hit, near, wth = m.groups(); gap = float(gap); bad = []
    if gap > 0.06: bad.append('浮き')
    if gap < -0.03: bad.append('沈み')
    if hit: bad.append('貫通 ' + hit)
    if near: bad.append('食込 ' + near)
    w = re.sub(r':-?[\d.]+', '', wth)
    if w: bad.append('重なり ' + w)
    if not bad: continue
    for b in bad:
        k = (ch, tm, who, b, round(float(x) / .5), round(float(y) / .5))
        g = G.setdefault(k, {'n': 0, 'seen': 0, 't0': t, 'ctx': ctx, 'pos': (x, y, z), 'g': [], 'on': on, 'w': wth, 'far': far})
        g['n'] += 1; g['seen'] += seen == '1'; g['g'].append(gap); g['far'] = min(g['far'], far, key=float)
print(n, '回ぶん、', len(G), '種')
for (ch, tm, who, b, *_), g in G.items():
    if g['seen'] == 0 and '--all' not in sys.argv: continue
    print(f"{ch:7}{tm:5}{who:8}t{g['t0']:>6} {g['n']:3}秒 見{g['seen']:3} 近{g['far']:>5} ({','.join(g['pos'])}) {b[:90]}" + (f" {min(g['g']):.2f}〜{max(g['g']):.2f} {g['on']}" if b in ('浮き', '沈み') else f" {g['w']}" if b.startswith('重') else '') + f" ｜{g['ctx']}")
