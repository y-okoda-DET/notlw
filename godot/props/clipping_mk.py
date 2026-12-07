# 新聞の切り抜き（証言の部屋、レビュー⑤）。縦組みの見出しと、読めない本文の行（灰色の点の列）
from PIL import Image, ImageDraw, ImageFont, ImageFilter
import random
random.seed(7)
W, H = 900, 1200
im = Image.new('RGB', (W, H), (226, 216, 190))
d = ImageDraw.Draw(im)
# paper grain and yellowing
for i in range(26000):
    x, y = random.randrange(W), random.randrange(H)
    c = random.randint(-10, 8)
    d.point((x, y), fill=(214 + c, 204 + c, 176 + c))
SER = '/usr/share/fonts/opentype/noto/NotoSerifCJK-Bold.ttc'
f_big = ImageFont.truetype(SER, 92, index=0)
f_mid = ImageFont.truetype(SER, 52, index=0)
for idx in range(6):
    try:
        f = ImageFont.truetype(SER, 92, index=idx)
        if 'JP' in ' '.join(f.getname()): f_big = f; f_mid = ImageFont.truetype(SER, 52, index=idx); break
    except Exception: pass
ink = (32, 30, 28)
def vert(text, x, y, font, step):
    for ch in text:
        if ch in 'ー―':
            w = font.size * 0.12; d.rectangle((x + font.size / 2 - w / 2, y + font.size * 0.1, x + font.size / 2 + w / 2, y + font.size * 0.9), fill=ink)
        else:
            d.text((x, y), ch, font=font, fill=ink)
        y += step
# headline (right, vertical), sub-head beside it
vert('化学工場で事故', W - 140, 70, f_big, 100)
vert('沿岸の町に避難指示', W - 230, 90, f_mid, 58)
# a rule under the headlines' block and the body: columns of grey marks, read as type, not words
d.line((60, 840, W - 260, 840), fill=ink, width=3)
for col in range(14):
    x = W - 300 - col * 40
    if x < 50: break
    y = 70 if x > 60 else 70
    ymax = 820 if col < 12 else 820
    yy = 80
    while yy < ymax:
        if random.random() < 0.03: yy += 22; continue
        g = random.randint(80, 120)
        d.rectangle((x, yy, x + 22, yy + 18), fill=(g, g - 3, g - 8))
        yy += 26
for col in range(19):
    x = W - 70 - col * 40
    if x < 50: break
    yy = 870
    while yy < H - 60:
        g = random.randint(80, 120)
        d.rectangle((x, yy, x + 22, yy + 18), fill=(g, g - 3, g - 8))
        yy += 26
# a photo box (the factory at night, a dark square with a lighter smoke)
d.rectangle((60, 70, 330, 400), fill=(58, 56, 52))
for i in range(900):
    x, y = random.randint(70, 320), random.randint(80, 300)
    g = random.randint(90, 150)
    d.point((x, y), fill=(g, g, g - 6))
d.rectangle((60, 330, 330, 400), fill=(40, 38, 36))
im = im.filter(ImageFilter.GaussianBlur(0.8))
# cut edges: a little ragged
mask = Image.new('L', (W, H), 0); md = ImageDraw.Draw(mask)
pts = []
for x in range(0, W + 1, 30): pts.append((x, random.randint(4, 14)))
for y in range(0, H + 1, 30): pts.append((W - random.randint(4, 14), y))
for x in range(W, -1, -30): pts.append((x, H - random.randint(4, 14)))
for y in range(H, -1, -30): pts.append((random.randint(4, 14), y))
md.polygon(pts, fill=255)
out = Image.new('RGBA', (W, H), (0, 0, 0, 0)); out.paste(im, (0, 0), mask)
out.resize((600, 800), Image.LANCZOS).save(__file__.rsplit('/',1)[0] + '/clipping.png')
print('ok')
