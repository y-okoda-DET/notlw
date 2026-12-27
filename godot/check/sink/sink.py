# sink.gd の行を、人・部位ごとに続いている所でまとめる（長い順。近くの台詞を添える）
import re, sys
runs, live, say = [], {}, ''
for l in open(sys.argv[1], encoding='utf-8', errors='replace'):
    if l.startswith('SAY '): say = l[4:44].strip()
    m = re.match(r'SINK ([\d.]+) (\S*) ?(\S+) (\S+) frac=([\d.]+) deep=([\d.]+) in=(\S*) x=(\S+) z=(\S+) d=(\S+) seen=(\d)', l)
    if not m: continue
    t = float(m[1]); k = (m[3], m[4]); r = live.get(k)
    if r is None or t - r['t1'] > 2.6: r = live[k] = dict(k=k, t0=t, t1=t, n=0, seen=0, fr=0, deep=0, bone=m[7], at=(m[8], m[9]), d=99, say=say); runs.append(r)
    r['t1'] = t; r['n'] += 1; r['seen'] += int(m[11]); r['d'] = min(r['d'], float(m[10]))
    if float(m[5]) > r['fr']: r.update(fr=float(m[5]), bone=m[7])
    r['deep'] = max(r['deep'], float(m[6]))
for r in sorted(runs, key=lambda r: r['seen'] * r['fr'] * min(r['deep'], 8)):
    if r['seen']: print('%-8s %-10s %6.0f-%6.0f秒 画に%3d秒 割合%.2f 深さ%4.1fcm %-8s (%s,%s) 目から%.1fm「%s」' % (*r['k'], r['t0'], r['t1'], r['seen'], r['fr'], r['deep'], r['bone'], *r['at'], r['d'], r['say']))
