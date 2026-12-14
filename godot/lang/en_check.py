"""Format check of the English (下訳用のスキル jp-to-en-localization, translation.md「検査スクリプト」).
  python3 godot/lang/en_check.py          -> prints one line per finding, and a count per kind
Kinds: MISSING (no English) / JA_LEFT (kana or kanji left in a line that is on screen) / FULLWIDTH (full-width signs
and letters) / TOKENS (%s %d %.1f, #, ~~~, \\n differ in number) / LONG (a subtitle over 80 letters = more than two
lines of about 40) / SHARED (one Japanese key used in more than one place: one English for all of them, read it in each)
/ CASE (a spoken line that starts with a small letter) / NAME (a romanised name spelled another way)."""
import re, sys, os, collections
L = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, L)
import table
JA = re.compile(r'[ぁ-んァ-ヶ一-龯々]')
FW = re.compile(r'[！-～　「」『』（）［］｛｝【】、。・…―‥“”]')
NAMES = ['Mio', 'Natsuki', 'Kiryu', 'Taiga', 'Makoto', 'Yota']
BAD = re.compile(r'\b(Kiryuu|Youta|Yohta|Taigah|Natuki|Mioo)\b')

def tokens(s):
    return (len(re.findall(r'%[-.\d]*[sdf]', s)), s.count('#'), len(re.findall(r'~+', s)), s.count('\\n'))

def main():
    cols, body, rows = table.build()
    out = collections.defaultdict(list)
    for r in rows:
        ja, en = r['ja'], r['en']
        if not en: out['MISSING'].append(r); continue
        if en == ja: continue   # left in Japanese on purpose (not words on screen)
        if JA.search(en): out['JA_LEFT'].append(r)
        if FW.search(en): out['FULLWIDTH'].append(r)
        if tokens(ja) != tokens(en): out['TOKENS'].append(r)
        if r['kind'] in ('line', 'card', 'choice') and len(en) > 80: out['LONG'].append(r)
        if r['uses'] and int(r['uses']) > 1 and r['kind'] != 'name': out['SHARED'].append(r)
        if r['who'] and en[:1].islower(): out['CASE'].append(r)
        if BAD.search(en): out['NAME'].append(r)
    for k, rs in out.items():
        for r in rs: print('%-9s %s %-24s %s | %s' % (k, r['id'], r['where'], r['ja'][:40], r['en'][:70]))
    print('---', {k: len(v) for k, v in out.items()})

if __name__ == '__main__':
    main()
