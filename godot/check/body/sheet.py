"""人物の体の確認の一覧を作る（2027-01-01）。body.sh の出力から、体が大きく映る場面ごとに1件、番号をつけてスマホで見る画にする。
    python3 godot/check/body/sheet.py $WORK/body/<名前> <出力フォルダ> [最小の画面の高さ 0.18]
出力：一覧_01.jpg …（1枚に3件、幅1080）、一覧.md（番号・場面・人・印と理由・測った値）、items.tsv
印は骨の角度から機械で付けた「疑い」。画で見て決めるのは人。"""
import sys, os, csv, collections
from PIL import Image, ImageDraw, ImageFont, ImageOps

src, out = sys.argv[1], sys.argv[2]
MINH = float(sys.argv[3]) if len(sys.argv) > 3 else 0.18
AFTER = float(sys.argv[4]) if len(sys.argv) > 4 else -1.0   # 2回目：この通しの秒より後の場面だけ
START = int(sys.argv[5]) if len(sys.argv) > 5 else 1        # 2回目：番号をここから
os.makedirs(out, exist_ok=True)
FONT = '/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc'
FB = '/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc'
f_num = ImageFont.truetype(FB, 64); f_h = ImageFont.truetype(FB, 34); f_t = ImageFont.truetype(FONT, 30); f_s = ImageFont.truetype(FONT, 24)

NAMES = {'kikite': '聞き手', 'mio': '澪', 'natsuki': '夏希', 'kiryu': '桐生', 'taiga': '大河', 'makoto': '真琴', 'yota': '陽太', 'asker': '聞き手'}
def who_jp(w):
    if w in NAMES: return NAMES[w]
    for k, v in NAMES.items():
        if k in w.lower(): return v
    return w.split('/')[0]

def chap_jp(ch, tm):
    c = ch
    if ch in ('', 'h20', 'h21', 'h22', 'door'): c = '第2章' + ('（扉）' if ch == 'door' else '')
    elif ch == 'ch0': c = '序章'
    elif ch.startswith('i') and ch[1:].isdigit(): c = '証言' + '一二三'[int(ch[1:]) - 1]
    elif ch.startswith('ch'):
        rest = ch[2:]; num = ''.join(x for x in rest.split('_')[0] if x.isdigit())
        c = f'第{num}章'
    if tm:
        last = tm.startswith('y') and tm[1:].isdigit()
        t = tm[1:] if (tm.startswith('t') or last) and tm[1:].isdigit() else tm
        if t.isdigit(): t = f'{int(t[:-2] or 0)}時{t[-2:]}分' if len(t) > 2 else f'{int(t)}時'
        elif t == 'dusk': t = '夕方'
        c += f'・{"去年の" if last else ""}{t}'
    return c

SIDE = {'l': '左', 'r': '右'}
def reason(part, v):
    p, _, sd = part.rpartition('_') if part[-2:] in ('_l', '_r') else (part, '', '')
    s = SIDE.get(sd, '')
    v = float(v)
    if p.startswith('腕の長さ_上腕'): return f'{s}の上腕の骨が元の長さの {v:.2f} 倍（伸び縮み）'
    if p.startswith('腕の長さ_前腕'): return f'{s}の前腕の骨が元の長さの {v:.2f} 倍（伸び縮み）'
    if p == 'ひじの逆曲がり': return f'{s}ひじが逆に曲がっている疑い'
    if p == 'ひじの向き_内': return f'{s}ひじが体の内側を向く（上腕が内にねじれて見える）'
    if p == 'ひじの向き_前': return f'{s}ひじが前を向いている（手は肩より下）'
    if p == '上腕のねじれ': return f'{s}上腕が軸まわりに {v:+.0f}° ねじれている（目安 ±80° まで）'
    if p == '前腕の回り_骨': return f'{s}前腕が棒ごと {v:+.0f}° 回っている（ひじ側は回らないはず、目安 ±45°）'
    if p == '前腕のひねり_合計': return f'{s}上腕から手までのひねり {v:+.0f}°（人は約 ±90°）'
    if p == '手首の折れ': return f'{s}手首が {v:.0f}° 折れている（目安 80° まで）'
    if p == '手首だけのねじれ': return f'{s}手首だけが {v:+.0f}° ねじれている（前腕の回る範囲を超える、目安 ±100°）'
    if p == '手が胴に近い': return f'{s}手が胴に埋まっている疑い（背骨の芯から {v*100:.0f}cm）'
    if p == 'ひざの逆曲がり': return f'{s}ひざが逆に曲がっている疑い'
    if p == '首の曲がり': return f'首（胸に対する頭）が {v:.0f}° 傾いている（目安 60° まで）'
    if p == '首のねじれ': return f'首が {v:+.0f}° ねじれている（目安 ±80° まで）'
    return f'{part} {v}'

def status(who, ch, tm, part):
    arm = any(k in part for k in ('腕', 'ひじ', '手首', '手が'))
    if who == 'natsuki' and arm and ('0330' in tm or ch.startswith('ch11') or 'tape' in ch): return '直し中（入口）'
    if who == 'mio' and arm and ch.startswith('i'): return 'OK済み（01-01）'
    return ''

# 印の線（body.gd の線より、ここで決め直す。測り直さずに変えられる）
LIMIT = {'上腕のねじれ': 80, '前腕の回り_骨': 45, '前腕のひねり_合計': 100, '手首の折れ': 80, '手首だけのねじれ': 100, '首の曲がり': 60, '首のねじれ': 80}
def judge(part, v, fl):
    p = part[:-2] if part[-2:] in ('_l', '_r') else part
    if p == 'ひじの向き_前': return False   # 寝ている人・座って膝に手を置く人で当たりすぎた（2027-01-01）
    if p in LIMIT: return abs(float(v)) > LIMIT[p]
    return fl

shots = {}
with open(f'{src}/shots.tsv') as f:
    for r in csv.DictReader(f, delimiter='\t'): shots[int(r['n'])] = r
inst = collections.OrderedDict()
with open(f'{src}/body.tsv') as f:
    for r in csv.DictReader(f, delimiter='\t'):
        k = (int(r['n']), r['who'])
        d = inst.setdefault(k, {'h': float(r['screen_h']), 'on': int(r['onscreen']), 'seen': int(r['seen']), 'box': r['box'], 'parts': {}})
        d['parts'][r['part']] = (r['value'], judge(r['part'], r['value'], r['flag'] == '1'))

# runs: the same person in the same chapter, shots close together
SKIP_CH = ('ch1car',)   # inside the car: the body is behind the car (the car has no collider, the ray sees through)
cand = [(n, w, d) for (n, w), d in inst.items() if n in shots and d['on'] >= 4 and d['seen'] >= 4 and d['h'] >= MINH and shots[n]['chapter'] not in SKIP_CH and not w.startswith('kikite')]   # the asker: the room has no colliders, the ray sees him through the camera's back
runs = []
last = {}
for n, w, d in sorted(cand, key=lambda x: x[0]):
    ch = shots[n]['chapter']
    key = (ch, w)
    if key in last and n - last[key][-1][0] <= 4: last[key].append((n, d))
    else:
        last[key] = [(n, d)]; runs.append((ch, w, last[key]))
    last[key] = last[key]

items = []
for ch, w, run in runs:
    flagged = [(n, d) for n, d in run if any(fl for _, fl in d['parts'].values())]
    pool = flagged or run
    n, d = max(pool, key=lambda x: x[1]['h'])
    # every mark seen in the run, with its worst value
    marks = {}
    for m, dd in run:
        for p, (v, fl) in dd['parts'].items():
            if fl and (p not in marks or abs(float(v)) > abs(float(marks[p][0]))): marks[p] = (v, m)
    items.append({'n': n, 'who': w, 'd': d, 'ch': ch, 'tm': shots[n]['time'], 'marks': marks, 'span': (run[0][0], run[-1][0]), 'shot': shots[n]})
# the same person held in the same pose in several scenes (the body in the hall): one item, the others named
merged = {}
keep = []
for it in sorted(items, key=lambda it: -it['d']['h']):
    if it['marks']:
        k = (it['who'], tuple(sorted((p, round(float(v))) for p, (v, m) in it['marks'].items())))
        if k in merged: merged[k]['also'].append(chap_jp(it['ch'], it['tm'])); continue
        merged[k] = it
    it['also'] = []
    keep.append(it)
items = keep
items = [it for it in items if float(it['shot']['clock']) > AFTER]
# big bodies first; within the same size, marked first
items.sort(key=lambda it: (-round(it['d']['h'], 1), -len(it['marks'])))

W = 1080
def tile(it, num):
    im = Image.open(f'{src}/{it["n"]:04d}.png').convert('RGB')
    x0, y0, x1, y1 = map(float, it['d']['box'].split(','))
    h = max(y1 - y0, 60); cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    ch_ = min(im.height, max(h * 1.6 + 80, im.height * 0.6)); cw = min(im.width, ch_ * 1.5)
    bx = max(0, min(im.width - cw, cx - cw / 2)); by = max(0, min(im.height - ch_, cy - ch_ / 2))
    crop = im.crop((int(bx), int(by), int(bx + cw), int(by + ch_)))
    crop = crop.resize((W, int(W * crop.height / crop.width)))
    if crop.height > 700: crop = crop.crop((0, (crop.height - 700) // 2, W, (crop.height - 700) // 2 + 700))
    side = None
    sp = f'{src}/{it["n"]:04d}_{it["who"].replace("/", "_")}.png'
    if not os.path.exists(sp):   # the side view taken for this person at the first mark of the run
        for m in range(it['span'][0], it['span'][1] + 1):
            q = f'{src}/{m:04d}_{it["who"].replace("/", "_")}.png'
            if os.path.exists(q): sp = q; break
    if not os.path.exists(sp):   # else the nearest one of the same person in the same chapter
        near = [m for m in shots if shots[m]['chapter'] == it['ch'] and abs(m - it['n']) <= 3 and os.path.exists(f'{src}/{m:04d}_{it["who"].replace("/", "_")}.png')]
        if near:
            m = min(near, key=lambda m: abs(m - it['n']))
            sp = f'{src}/{m:04d}_{it["who"].replace("/", "_")}.png'; it['side_n'] = m
    if os.path.exists(sp):
        side = Image.open(sp).convert('RGB').resize((W, W * 9 // 16))
        # night: lift the dark so the shape reads on a phone (only this near view; the game's view is left as it is)
        side = ImageOps.autocontrast(side, cutoff=1); side = side.point(lambda v: int(255 * (v / 255) ** 0.6))
    lines = []
    for p, (v, m) in sorted(it['marks'].items()):
        st = status(it['who'], it['ch'], it['tm'], p)
        lines.append(('● ' + reason(p, v)) + (f' ［{st}］' if st else ''))
    if not lines: lines = ['機械の印なし（形は画で見てください）']
    if it['who'] == 'mio' and it['ch'].startswith('i'): lines.append('証言の澪の腕と手首は 01-01 に OK 済み（ほかの所を見てください）')
    if it.get('also'): lines.append('同じ形：' + '、'.join(dict.fromkeys(it['also'])))
    txt_w = W - 40
    # wrap lines
    wrapped = []
    dr0 = ImageDraw.Draw(Image.new('RGB', (10, 10)))
    for L in lines:
        cur = ''
        for c in L:
            if dr0.textlength(cur + c, font=f_t) > txt_w: wrapped.append(cur); cur = '　' + c
            else: cur += c
        wrapped.append(cur)
    th = len(wrapped) * 40 + 20
    H = 100 + crop.height + (side.height + 10 if side else 0) + th + 30
    t = Image.new('RGB', (W, H), (245, 240, 228)); dr = ImageDraw.Draw(t)
    dr.text((20, 8), f'{num}', font=f_num, fill=(180, 30, 30))
    dr.text((20 + dr.textlength(f'{num}', font=f_num) + 24, 22), f'{who_jp(it["who"])}　{chap_jp(it["ch"], it["tm"])}', font=f_h, fill=(20, 20, 20))
    dr.text((W - 20 - dr.textlength(f'通し {float(it["shot"]["clock"]):.0f}秒', font=f_s), 34), f'通し {float(it["shot"]["clock"]):.0f}秒', font=f_s, fill=(90, 90, 90))
    t.paste(crop, (0, 100))
    y = 100 + crop.height + 10
    if side:
        t.paste(side, (0, y)); dr.rectangle((0, y, 420, y + 36), fill=(0, 0, 0)); dr.text((8, y + 4), '近くから（刷りなし・明るさを上げた）', font=f_s, fill=(255, 255, 255)); y += side.height + 10
    tx = 20
    for i, L in enumerate(wrapped): dr.text((tx, y + 6 + i * 40), L, font=f_t, fill=(40, 40, 40) if L.startswith('同じ形') or L.startswith('機械') or L.startswith('証言の澪') else (150, 20, 20))
    dr.line((0, H - 4, W, H - 4), fill=(60, 60, 60), width=4)
    return t

PER = 3
pages = []
md = ['# 人物の体の確認の一覧', '', f'本体の最新（版382 の家と人物＋main のスクリプト）を序章から自動で通して撮った。体が画面の高さの {MINH:.0%} 以上に映る場面を、大きい順に並べた。印は骨の角度から機械で付けた疑い。', '',
      '| 番号 | 人 | 場面 | 通しの秒 | 印 |', '|---|---|---|---|---|']
rows = []
for i in range(0, len(items), PER):
    ts = [tile(it, START + i + j) for j, it in enumerate(items[i:i + PER])]
    pg = Image.new('RGB', (W, sum(x.height for x in ts)), (255, 255, 255)); y = 0
    for x in ts: pg.paste(x, (0, y)); y += x.height
    p = f'{out}/一覧_{START + i:02d}-{START + i + len(ts) - 1:02d}.jpg'; pg.save(p, quality=84); pages.append(p)
for i, it in enumerate(items):
    ms = '／'.join(reason(p, v) + (f'［{status(it["who"], it["ch"], it["tm"], p)}］' if status(it["who"], it["ch"], it["tm"], p) else '') for p, (v, m) in sorted(it['marks'].items())) or '―'
    md.append(f'| {START + i} | {who_jp(it["who"])} | {chap_jp(it["ch"], it["tm"])} | {float(it["shot"]["clock"]):.0f} | {ms} |')
    rows.append([START + i, it['who'], it['ch'], it['tm'], it['n'], it['shot']['clock'], it['shot']['name'], f'{it["d"]["h"]:.2f}', ';'.join(f'{p}={v}' for p, (v, m) in it['marks'].items())])
open(f'{out}/一覧.md', 'w').write('\n'.join(md) + '\n')
with open(f'{out}/items.tsv', 'w') as f:
    f.write('no\twho\tchapter\ttime\tshot\tclock\tname\tscreen_h\tmarks\n')
    for r in rows: f.write('\t'.join(map(str, r)) + '\n')
print(f'{len(items)} 件、{len(pages)} 枚 → {out}')
