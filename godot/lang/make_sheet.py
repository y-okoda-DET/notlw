"""The sheet for the person who corrects the English (ご友人): one row per line, in the order the game plays them.
  python3 godot/lang/make_sheet.py [out.xlsx]   (default: $WORK/英語の下訳.xlsx; needs openpyxl)
Columns: 番号 / 章と場面 / かたまり / 話す人→相手 / 日本語 / 下訳 / 要 / 同じ言葉の組 / 直した英語 / 気づき.
Left out on purpose (やること一覧 1-07 ②): the answers' marks (本当／嘘＝…), the night's record ［flag］, the authors' notes,
and the lines that are not words on screen (en == ja: code markers, debug prints, cut names)."""
import csv, os, re, sys
import openpyxl
from openpyxl.styles import Alignment, Font, PatternFill
L = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, L)
import table
WHO = {'澪': 'Mio', '夏希': 'Natsuki', '桐生': 'Kiryu', '大河': 'Taiga', '真琴': 'Makoto', '陽太': 'Yota', '聞き手': 'Interviewer',
       '警察官': 'Police officer'}
# 要の行: the words that come back in another scene (docs/資料/英語の下訳_用語集と書き方.md 6) and the quotes
GROUPS = [
    ('去年の言い逃れ', r'朝起きたら、?いなかった'), ('朝まで誰も入れるな', r'朝まで、?誰も入れ'), ('俺でもだ', r'俺でもだ'),
    ('今年は最後まで撮る', r'俺が最後まで撮る|最後まで、撮っていました'),
    ('扉ごしの問い', r'何ともないの？|^……?夏希は？$|「夏希は？」|外で、誰かに会った|大河くんの声、聞こえてた'),
    ('ここじゃなかった', r'ここじゃなかった|ここ、じゃ、なかった|ここ、……じゃ|ここじゃ、なかった'),
    ('3時半', r'三脚を取りました|血だらけで'), ('3時半の問い', r'三時半に、何が見えましたか'),
    ('ひとりじゃ無理', r'ひとりじゃ'), ('開けて、怪我した', r'開けて、怪我した|開けて。怪我した'), ('どうせふざけてる', r'ふざけてる'),
    ('ルール', r'ルール１|ルール３|夜は、?外に出るな|頭を狙え'), ('上映用', r'上映用'), ('記録しておく', r'記録しておく'),
    ('陽太の', r'^陽太の、$|「陽太の」'), ('玄関灯', r'玄関灯'), ('貸してくれた', r'貸してくれ'), ('夜まで続いた', r'夜まで続'),
    ('最後の言葉', r'いおう。いっしょに|一緒に言ってくれる'), ('来ないで', r'来ないで。あなたまで'), ('ゾンビなんていない', r'ゾンビなんて、いない'),
    ('わかった（23時）', r'^……わかった。$'), ('映画の引用', r'^“|“'),
]
def group_of(ja):
    for g, rx in GROUPS:
        if re.search(rx, ja): return g
    return ''

def main(out):
    cols, body, rows = table.build()
    by = {r['id']: r for r in rows}
    wb = openpyxl.Workbook()
    read = wb.active; read.title = '読み方'
    for line in open(L + '/sheet_readme.txt', encoding='utf-8'): read.append([line.rstrip('\n')])
    read.column_dimensions['A'].width = 120
    head = ['番号', '章と場面', 'かたまり', '話す人→相手', '日本語', '下訳', '要', '同じ言葉の組', '直した英語', '気づき']
    sheets = {'後': wb.create_sheet('23時より後（先に）'), '序': wb.create_sheet('序章〜23時'), '画面': wb.create_sheet('画面の字')}
    bold = Font(bold=True); key = PatternFill('solid', fgColor='FCE4B6')
    for ws in sheets.values():
        ws.append(head)
        for c in ws[1]: c.font = bold
        for col, w in zip('ABCDEFGHIJ', [7, 22, 16, 16, 50, 50, 4, 14, 50, 24]): ws.column_dimensions[col].width = w
        ws.freeze_panes = 'E2'
    n = {'後': 0, '序': 0, '画面': 0}; nkey = 0
    order = [p for p in table.PART if table.PART[p][0] == '後'] + [p for p in table.PART if table.PART[p][0] == '序'] + ['ui']
    for part in order:
        f = L + '/en/%s.tsv' % part
        if not os.path.exists(f): continue
        for line in open(f, encoding='utf-8'):
            if line.startswith('#') or not line.strip(): continue
            i = line.split('\t')[0]
            r = by.get(i)
            if not r or not r['en'] or r['en'] == r['ja'] or r['dev']: continue
            side = table.PART.get(r['part'], ('画面',))[0]
            ws = sheets[side]; n[side] += 1
            who = r['who'] or ''
            if r['kind'] == 'name': who = '（名前の欄）'
            elif who:
                base = re.sub(r'（.*）', '', who)
                who = WHO.get(base, base) + who[len(base):] + ('（証言・左上）' if r['testimony'] else '')
                if r['to']: who += '→' + WHO.get(r['to'], r['to'])
            elif r['kind'] == 'mission': who = '澪の目当て（左上）'
            elif r['kind'] == 'card': who = 'Mio（選ぶ答え）'
            elif r['kind'] == 'choice': who = 'Mio（選ぶ言葉）'
            elif r['kind'] in ('note',): who = '（注・音）'
            elif r['kind'] == 'code': who = '（画面）'
            else: who = '（地の字・カード）'
            g = group_of(r['ja'])
            ws.append([i, r['scene'], r['block'] if r['kind'] != 'code' else '', who, r['ja'], r['en'], '★' if g else '', g, '', ''])
            if g:
                nkey += 1
                for c in ws[ws.max_row]: c.fill = key
    for ws in sheets.values():
        for row in ws.iter_rows(min_row=2):
            for c in row: c.alignment = Alignment(wrap_text=True, vertical='top')
    gl = wb.create_sheet('用語集')
    for line in open(os.path.dirname(os.path.dirname(L)) + '/docs/資料/英語の下訳_用語集と書き方.md', encoding='utf-8'):
        line = line.rstrip('\n')
        if line.startswith('|---'): continue
        gl.append([x.strip() for x in line.strip('|').split('|')] if line.startswith('|') else [line])
    for col, w in zip('ABCD', [40, 60, 50, 40]): gl.column_dimensions[col].width = w
    wb.save(out)
    print(out, n, '要の行', nkey)

if __name__ == '__main__':
    main(sys.argv[1] if len(sys.argv) > 1 else os.environ.get('WORK', '/tmp') + '/英語の下訳.xlsx')
