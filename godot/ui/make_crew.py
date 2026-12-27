"""撮影隊の貼った紙（2026-12-25、ユーザー「足してオッケー」）: what the crew taped up in the hall for tonight's shoot.

  crew_c09 .. crew_c13  Kiryu's storyboards, drawn the way his C-12 is (make_conte.py): a frame of the house shot in
                        the game with the print off, made into a pencil sketch, his notes in his hand (Yomogi)
  crew_c12              his C-12 itself (conte_12.png, the sheet Mio is handed in 第1章)
  crew_plan             the day's running order in Natsuki's hand (Zen Kurenaido): she runs the shoot (企画書 人物表)

    python3 godot/ui/make_crew.py <dir of house_shots.py stills, PRINT=0, dusk>
The stills: PCK=<pck> PRINT=0 GARGS="--chklight=0.35 --pexp=1.0 --nochars --noclip" RES=1600x1200 \
            python3 godot/house_shots.py dusk genkan,hall,dining,tripod
Writes blender/crew/crew_*.png (in git, outside godot/ so the pack does not carry them twice); blender/wear_tex.py
copies them to godot/assets/wear/, where the Decals load them.
The texts say nothing the story does not: the scene numbers are the circle's own film, the plan says no clock time the story
does not (ch1: curry on arriving, shooting from dusk, the screening after the shoot; ch2: still shooting at 8 when the
power goes). No Yota on any sheet (試作331), no text on the floor marks. The English version keeps the Japanese hand
(as the guestbook): wall paper, nothing to read in play."""
import sys
if "--overwrite-handdrawn" not in sys.argv: sys.exit("止めた：絵コンテはユーザーの手描き（2026-12-26）。ここを走らせると手描きが消える")
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE); sys.path.insert(0, os.path.join(HERE, '..', '..', 'blender')); import paths as P
import numpy as np, cv2
from PIL import Image, ImageDraw, ImageFont, ImageFilter
import make_conte as MC

PAPER = np.array([241, 236, 223], np.float32)
PEN = (8, 44, 104)   # darker than conte_12.png's blue: on a wall in the evening light the pen has to survive the print
KIRYU = f'{P.REPO}/assets/fonts/Yomogi-Regular.ttf'
NATSUKI = f'{P.REPO}/assets/fonts/ZenKurenaido-Regular.ttf'

BOARDS = [   # (still, file, scene, cut, notes)
    ('genkan', 'crew_c09', 'S#3　玄関', 'C-9', ['上がり框から', '扉まで', '', '・ひき']),
    ('tripod', 'crew_c10', 'S#3　玄関', 'C-10', ['三脚ごしに', '扉', '', '・FIX']),
    ('hall', 'crew_c11', 'S#4　廊下', 'C-11', ['階段の下から', '手持ちで', '', '・ゆっくり']),
    ('dining', 'crew_c13', 'S#5　食堂', 'C-13', ['テーブル', '寄り', '', '・椅子ひとつ空ける']),
]

def paper(w, h, seed):
    rng = np.random.default_rng(seed)
    b = np.ones((h, w, 3), np.float32) * PAPER
    fib = cv2.GaussianBlur(rng.normal(0, 1, (h, w)).astype(np.float32), (0, 0), 1.2) * 2.5 + cv2.GaussianBlur(rng.normal(0, 1, (h, w)).astype(np.float32), (0, 0), 30) * 6
    return b + fib[..., None], rng

def board(still, scene, cut, notes, seed):
    im = MC.crop43(Image.open(still).convert('RGB'))
    ink = MC.sketch(im, seed)
    SW, SH = 2000, 1414
    base, rng = paper(SW, SH, seed)
    fw = 1240; fh = fw * 3 // 4; fx, fy = 110, 230
    inkr = cv2.resize(ink, (fw, fh), interpolation=cv2.INTER_AREA)
    # on the wall they are seen from a metre or two through the print: the pencil drawn over heavier (a marker's line), or
    # the frame dissolves into the dots and the sheet reads as a blank card
    inkr = np.clip(cv2.dilate(inkr, np.ones((5, 5), np.uint8)) * 1.8, 0, 1)
    g = np.array(PEN, np.float32)
    r = base[fy:fy + fh, fx:fx + fw]; base[fy:fy + fh, fx:fx + fw] = r * (1 - inkr[..., None] * .92) + g * inkr[..., None] * .92
    out = Image.fromarray(np.clip(base, 0, 255).astype(np.uint8)); d = ImageDraw.Draw(out)
    def wob(p0, p1, w=4):
        pts = [(p0[0] + (p1[0] - p0[0]) * t / 14 + rng.normal(0, .9), p0[1] + (p1[1] - p0[1]) * t / 14 + rng.normal(0, .9)) for t in range(15)]
        d.line(pts, fill=PEN, width=w, joint='curve')
    for a, b in (((fx, fy), (fx + fw, fy)), ((fx + fw, fy), (fx + fw, fy + fh)), ((fx + fw, fy + fh), (fx, fy + fh)), ((fx, fy + fh), (fx, fy))):
        wob((a[0] - 6, a[1]), (b[0] + 6, b[1]), 9)
    F = lambda s: ImageFont.truetype(KIRYU, s)
    d.text((fx, 70), scene, font=F(86), fill=PEN, stroke_width=2, stroke_fill=PEN)
    d.text((fx + fw - 250, 70), cut, font=F(110), fill=PEN, stroke_width=3, stroke_fill=PEN)
    y = 260
    for t in notes:
        if t: d.text((fx + fw + 70, y), t, font=F(68 if not t.startswith('・') else 54), fill=PEN, stroke_width=2, stroke_fill=PEN)
        y += 90
    return out.filter(ImageFilter.GaussianBlur(.5))

def plan():
    # landscape like the storyboards, so that it takes its place in their grid on the wall
    W, H = 2000, 1414
    base, rng = paper(W, H, 41)
    out = Image.fromarray(np.clip(base, 0, 255).astype(np.uint8)); d = ImageDraw.Draw(out)
    F = lambda s: ImageFont.truetype(NATSUKI, s)
    k = dict(fill=PEN, stroke_width=2, stroke_fill=PEN)
    d.text((120, 90), '撮影の段取り', font=F(140), fill=PEN, stroke_width=3, stroke_fill=PEN)
    d.text((1020, 130), '8/14', font=F(110), **k)
    rows = [('夕方', 'S#3・4　玄関・廊下'), ('', '（リハ → 本番）'), ('夕飯', 'カレー'), ('夜', 'S#5・6　食堂・二階'),
            ('撮影のあと', '上映会（居間）')]
    y = 330
    for a_, b_ in rows:
        d.text((140, y), a_, font=F(92), **k); d.text((640, y), b_, font=F(92), **k)
        d.line([(130 + rng.normal(0, 2), y + 140), (W - 130 + rng.normal(0, 2), y + 140 + rng.normal(0, 3))], fill=PEN, width=6)
        y += 172
    d.text((140, y + 50), '定点（C-12）は朝まで回す', font=F(92), **k)
    return out.filter(ImageFilter.GaussianBlur(.5))

OUT = os.path.join(HERE, '..', '..', 'blender', 'crew')
SZ = (768, 543)   # .3 m of paper at 2.5 px/mm: more than the print shows from the hall, and the pack stays small

if __name__ == '__main__':
    src = sys.argv[1]; os.makedirs(OUT, exist_ok=True)
    for i, (v, name, scene, cut, notes) in enumerate(BOARDS):
        board(f'{src}/dusk_{v}.png', scene, cut, notes, 20 + i).resize(SZ, Image.LANCZOS).save(f'{OUT}/{name}.png', optimize=True)
        print('BOARD', name)
    # C-12 as Mio was handed it, its lines made as heavy as the others' for the wall
    c = np.asarray(Image.open(f'{HERE}/conte_12.png').convert('RGB'), np.float32)
    ink = np.clip((PAPER - c).max(-1) / 140, 0, 1)
    ink = np.clip(cv2.dilate(ink, np.ones((3, 3), np.uint8)) * 1.4, 0, 1)[..., None]
    c = PAPER * (1 - ink * .92) + np.array(PEN, np.float32) * ink * .92
    Image.fromarray(np.clip(c, 0, 255).astype(np.uint8)).resize(SZ, Image.LANCZOS).save(f'{OUT}/crew_c12.png', optimize=True)
    plan().resize(SZ, Image.LANCZOS).save(f'{OUT}/crew_plan.png', optimize=True)
    print('CREW_OK')
