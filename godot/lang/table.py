"""The translators' table: every key of lang/text.csv with where it is, who says it and to whom, and the draft English.

  python3 godot/lang/table.py            -> godot/lang/en_table.csv (all columns, for us; the friend's sheet is made from it
                                            by make_sheet.py, without the marks that give the plot away)
  python3 godot/lang/table.py --csv      -> also writes the en column of lang/text.csv (only when every line has one:
                                            NOTES.md「画面の文章と言語」, an empty cell shows as nothing)

The draft English lives in godot/lang/en/*.tsv, one file per part of the game, lines "id<TAB>ja<TAB>en" (id = the first 6
hex of the sha1 of the key, so a line keeps its id when other lines move; a key that changes by one letter is a new id
and shows up as missing). Lines starting with # are notes. The ja column there is only for reading; the key is the id.
"""
import collections, csv, glob, hashlib, os, re, sys

L = os.path.dirname(os.path.abspath(__file__))
G = os.path.dirname(L)
sys.path.insert(0, L)
import story_lines

# the face draws the straight " as a closing mark, so a quote opened with ”: the game's column gets “ ” (2026-12-30). The drafts keep "
def curly(e): return re.sub(r'(^|[\s(\[\u2014\u201c])"', '\\1\u201c', e).replace('"', '\u201d')

def kid(k): return hashlib.sha1(k.encode('utf-8')).hexdigest()[:6]

# the parts, in the order they are translated (23時より後 first: 決定事項 2026-12-14) and the order they are played
PART = {
    'ch0': ('序', '序章「夜明け」 5時、玄関'), 'ch1': ('序', '第1章「定点」 行きの車と夕方の撮影'),
    'ch2_20': ('序', '第2章「籠城」 20時 停電・発電機・ラジオ・板'), 'ch2_21': ('序', '第2章 21時「話がある」・22時 夏希が車へ'),
    'ch2_23': ('序', '第2章 23時 扉の前'),
    'ch3': ('後', '第3章「隔離」 0時〜3時'), 'ch8': ('後', '割り込み「監督」 2時、桐生のファインダー越し'),
    'ch4': ('後', '第4章「戻ってきたもの」 3時半 廊下'), 'ch5': ('後', '第5章「地下」 4時'),
    'ch6': ('後', '第6章「片づけ」 4時20分〜5時'), 'interview': ('後', '証言 一〜三（数か月後、澪の実家の客間。聞き手はノンフィクションの書き手）'),
    'ch7': ('後', '第7章「去年の夏」 一年前、陽太の目'), 'ch11': ('後', '第11章「再生」 数か月後、手すりのカメラのテープ'),
}
GD_PART = {'ch0.gd': 'ch0', 'car.gd': 'ch1', 'ch2_21.gd': 'ch2_21', 'door.gd': 'ch2_23', 'ch3.gd': 'ch3', 'doors.gd': 'ch3',
           'boarding.gd': 'ch2_20', 'ch8.gd': 'ch8', 'fps.gd': 'ch4', 'ch5.gd': 'ch5', 'ch6.gd': 'ch6',
           'interview.gd': 'interview', 'ch7.gd': 'ch7', 'tape.gd': 'ch11'}
WHO_EN = {}   # filled from en/names.tsv when it exists

def gd_occurrences(keys):
    occ = collections.defaultdict(list)
    ks = set(keys)
    for p in sorted(glob.glob(G + '/scripts/*.gd')):
        b = os.path.basename(p)
        if b.startswith('dbg') or b == 'daihon.gd': continue
        fn = ''
        for n, line in enumerate(open(p, encoding='utf-8'), 1):
            m = re.match(r'\s*(?:static\s+)?func\s+(\w+)', line)
            if m: fn = m.group(1)
            code = line.split('#', 1)[0] if '"' not in line else line
            for s in re.findall(r'"((?:[^"\\]|\\.)*)"', code):
                if s in ks: occ[s].append(dict(file=b, n=n, func=fn, code=line.strip()))
    return occ

DEV = re.compile(r'\bprint(err)?\(|push_(warning|error)\(|\bDBG\b|IKDBG')

def read_drafts():
    en, seen = {}, {}
    for p in sorted(glob.glob(L + '/en/*.tsv')):
        for n, line in enumerate(open(p, encoding='utf-8'), 1):
            line = line.rstrip('\n')
            if not line or line.startswith('#'): continue
            f = line.split('\t')
            if len(f) < 3: print('en: line not understood: %s:%d' % (os.path.basename(p), n)); continue
            i, e = f[0].strip(), f[2]
            if i in seen and en.get(i) != e: print('en: %s twice (%s, %s:%d)' % (i, seen[i], os.path.basename(p), n))
            en[i], seen[i] = e, '%s:%d' % (os.path.basename(p), n)
    return en

def build():
    rows = list(csv.reader(open(L + '/text.csv', encoding='utf-8')))
    cols, body = rows[0], rows[1:]
    keys = [r[0] for r in body]
    first, count = {}, collections.Counter()
    for e in story_lines.lines():
        for k, kind in ([(e['who'], 'name')] if e['who'] else []) + [(e['text'], e['kind'])]:
            count[k] += 1
            if k not in first: first[k] = dict(e, kind=kind, text=k)
    occ = gd_occurrences(keys)
    en = read_drafts()
    out = []
    for k in keys:
        r = dict(id=kid(k), ja=k, en=en.get(kid(k), ''), part='', scene='', where='', block='', kind='', who='', to='',
                 testimony='', cond='', t='', mark='', uses=count[k] + len(occ.get(k, [])), dev='')
        if k in first:
            e = first[k]
            r.update(part=e['file'], where='story/%s.txt:%d' % (e['file'], e['n']), block=e['block'], kind=e['kind'],
                     who=e['who'], to=e['to'], testimony='＊' if e['testimony'] else '', cond=e['cond'], t=e['t'], mark=e['mark'])
        elif k in occ:
            o = occ[k][0]
            r.update(part=GD_PART.get(o['file'], 'ui'), where='scripts/%s:%d' % (o['file'], o['n']), block=o['func'], kind='code')
            if all(DEV.search(x['code']) for x in occ[k]): r['dev'] = '開発用'
        r['scene'] = PART.get(r['part'], ('画面', '画面・設定・操作の案内'))[1] if r['part'] else ''
        out.append(r)
    return cols, body, out

if __name__ == '__main__':
    cols, body, out = build()
    F = ['id', 'part', 'scene', 'where', 'block', 'kind', 'who', 'to', 'testimony', 'cond', 't', 'mark', 'uses', 'dev', 'ja', 'en']
    with open(L + '/en_table.csv', 'w', encoding='utf-8', newline='') as f:
        w = csv.DictWriter(f, F, extrasaction='ignore', quoting=csv.QUOTE_ALL); w.writeheader(); w.writerows(out)
    have = sum(1 for r in out if r['en'])
    by = collections.Counter((r['part'] or '?', bool(r['en'])) for r in out)
    print('en_table.csv: %d lines, %d with English' % (len(out), have))
    for p in list(PART) + ['ui']:
        print('  %-10s %4d / %4d' % (p, by[(p, True)], by[(p, True)] + by[(p, False)]))
    if '--csv' in sys.argv:
        miss = [r for r in out if not r['en']]
        if miss: print('--csv: not written, %d lines have no English yet' % len(miss)); sys.exit(1)
        if 'en' not in cols: cols.append('en'); body = [r + [''] * (len(cols) - len(r)) for r in body]
        j = cols.index('en')
        for r, t in zip(body, out): r[j] = curly(t['en'])
        with open(L + '/text.csv', 'w', encoding='utf-8', newline='') as f:
            w = csv.writer(f, quoting=csv.QUOTE_ALL); w.writerow(cols); w.writerows(body)
        print('text.csv: en written')
