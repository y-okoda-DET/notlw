"""Read godot/story/*.txt the way the game does (scripts/daihon.gd, interview.gd, ch6.gd _flag_line) and give, line by
line, the words that reach the screen, with where they are and who says them. extract.py takes the keys from here;
table.py builds the translators' table from it.

What the game strips before it looks a line up (so the key must not have it either):
  - a time at the head (12.5 夏希：…, 23時の扉と第11章)
  - the night's record ［flag］ (a-z 0-9 _ only), then a time again
  - the speaker 名前： (with ＊ = the testimony, →相手 = whom they turn to)
  - in the choices of a chapter, the ？
  - in the interview: the ・ of a card, the marks after ｜ (本当／嘘=…), a // note at the end of a line
    （｜声=…: the words as she says them aloud, where they differ from the card: a line of its own)
  - in 第6章: × (struck out) and ↩ (a row put back) at the head
  - %s: the game puts 右 or 左 in before it looks the line up, so each is a key of its own
"""
import glob, os, re

G = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TIME = re.compile(r'^(\d+(?:\.\d+)?)\s+(.*)$')
FLAG = re.compile(r'^［([a-z0-9_]+)］\s*(.*)$')
PCT_ARGS = ['右', '左']   # story.gd B("カメラ.向き", …), B("ラジオ.ヒント2", …): the only words a %s in story/*.txt stands for

ORDER = ['ch0', 'ch1', 'ch2_20', 'ch2_21', 'ch2_23', 'ch3', 'ch8', 'ch4', 'ch5', 'ch6', 'interview', 'ch7', 'ch11']


def files():
    have = {os.path.basename(p)[:-4]: p for p in glob.glob(G + '/story/*.txt')}
    return [(f, have[f]) for f in ORDER if f in have] + sorted((f, p) for f, p in have.items() if f not in ORDER)


def lines():
    """yield one dict per line of words: file, n (line number), block, kind, who, to, testimony, cond, t, text, mark, indent"""
    for f, p in files():
        block = ''
        for n, raw in enumerate(open(p, encoding='utf-8').read().split('\n'), 1):
            s = raw.strip()
            if not s or s.startswith('//'): continue
            if s.startswith('【') and s.endswith('】'): block = s[1:-1]; continue
            indent = raw[:1] in (' ', '\t', '　')
            e = dict(file=f, n=n, block=block, kind='line', who='', to='', testimony=False, cond='', t='', text='', mark='', indent=indent)
            if f == 'interview' and '//' in s: s = s[:s.find('//')].rstrip()
            m = TIME.match(s)
            if m: e['t'], s = m.group(1), m.group(2).strip()
            m = FLAG.match(s)
            if m:
                e['cond'], s = m.group(1), m.group(2).strip()
                m = TIME.match(s)
                if m: e['t'], s = m.group(1), m.group(2).strip()
            if f == 'interview' and s.startswith('＞card '):   # the card between the testimonies: 上の字｜題 (interview.gd _card)
                for x in s[6:].split('｜'):
                    if x.strip(): yield dict(e, kind='card_title', text=x.strip())
                continue
            if not s or s.startswith('＞'): continue
            if f == 'interview' and s.startswith('？'): continue          # ？1 = how many to pick, not words
            if f == 'interview' and s.startswith('・'):
                parts = s[1:].split('｜')
                e['kind'], s, e['mark'] = 'card', parts[0].strip(), '｜'.join(x.strip() for x in parts[1:])
            elif s.startswith('？'): e['kind'], s = 'choice', s[1:].strip()
            elif s.startswith('◇'): e['kind'], s = 'mission', s[1:].strip()
            elif s[0] in '×↩':
                e['kind'], s = ('strike' if s[0] == '×' else 'row'), s[1:].strip()
            if e['kind'] in ('line', 'strike', 'row') and (s.startswith('［') or s.startswith('（')): e['kind'] = 'note'
            elif e['kind'] in ('line', 'strike', 'row') and '：' in s:
                who, s = s.split('：', 1)
                if who.endswith('＊'): e['testimony'], who = True, who[:-1]
                if '→' in who: who, e['to'] = who.split('→', 1)
                e['who'] = who
            e['text'] = s
            for x in e['mark'].split('｜'):
                if x.startswith('声='): yield dict(e, kind='line', who='澪', text=x[2:].strip(), mark='')
            if '%s' in s:
                for a in PCT_ARGS: yield dict(e, text=s.replace('%s', a))
            else:
                yield e


if __name__ == '__main__':
    for e in lines(): print(e['file'], e['n'], e['block'], e['kind'], e['who'], e['cond'], e['text'][:40], sep='\t')
