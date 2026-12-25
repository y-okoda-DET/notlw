# 時刻・章のカードと音の総点検（2026-12-25、試作360 #8）：通しの log から、カードごとに 出ていたコマ数（24コマ/秒）と、その間に鳴った音・出た字を並べる
import re, sys
# 台詞は、カードの消えるコマで始まる（log では DOWN の一つ前に出る）ので、1つまでは重なりではない
up = None; n = 0; bad = 0
for l in open(sys.argv[1], encoding='utf-8', errors='replace'):
    m = re.match(r'CARD (UP|DOWN) (\d+) (.*)', l)
    if m:
        if m[1] == 'UP': up = [int(m[2]), m[3].strip(), []]
        elif up:
            d = int(m[2]) - up[0]; n += 1; ng = d < 30 or sum(e.startswith('SAY') for e in up[2]) > 1; bad += ng
            print('%s %5.1f秒 「%s」 %s' % ('×' if ng else '○', d / 24, up[1][:60], ' / '.join(up[2])[:200])); up = None
    elif up and (l.startswith('SOUND one') or l.startswith('SAY ')): up[2].append(l.strip()[:50])
print('カード %d 枚、× %d' % (n, bad))
