"""一時半の地下のうめき声（2026-12-25、ユーザー、試作360 #18「レックしたうめき声が短い＆小さい」）。
ユーザーの録音（共有フォルダ 音/うめき声_2026-12-20、加工済みの 回ごと/take01〜10.wav）を続けて長くし、弱い所を持ち上げる。
  ch3_moan1  11.0 秒「（地下から、うめき声）」：1回目 → 間 → 10回目（低く長い）
  ch3_moan2  14.5 秒「（うめき声）」：3回目 → 間 → 4回目 → 間 → 6回目（だんだん弱く）
  python3 godot/sound/cut_moan.py <回ごと の場所>"""
import os, sys, numpy as np, soundfile as sf
D = sys.argv[1]; H = os.path.dirname(os.path.abspath(__file__)) + "/"
def take(i, g=0.0):
    y, sr = sf.read(f"{D}/take{i:02d}.wav"); a = np.abs(y); n = int(0.03 * sr)
    e = np.sqrt(np.convolve(y * y, np.ones(n) / n, "same")) + 1e-4
    y = y * np.minimum((0.25 / e) ** 0.55, 4.0)            # the quiet of the voice brought up, the loud kept
    m = int(0.12 * sr); k = np.nonzero(a > 0.01)[0][-1]; y = y[:min(len(y), k + m)]; y[-m:] *= np.linspace(1, 0, m)
    return y / np.abs(y).max() * 0.89 * 10 ** (g / 20), sr
def seq(L):
    out = []
    for i, g, gap in L:
        y, sr = take(i, g); out += [y, np.zeros(int(gap * sr))]
    return np.concatenate(out), sr
for n, L in (("ch3_moan1", [(1, 0, 0.45), (10, -1, 0)]), ("ch3_moan2", [(3, 0, 0.35), (4, -1.5, 0.5), (6, -4, 0)])):
    y, sr = seq(L); sf.write(H + n + ".wav", y, sr, subtype="PCM_16"); print(n, "%.2f s" % (len(y) / sr))
