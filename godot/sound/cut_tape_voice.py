"""第11章のテープの中の夏希の声（安達優菜さん）を切り直す（2026-12-25、ユーザー、試作360 #38「こもってるというか反響して聞こえる」）。
前の加工は、部屋の響き（混ぜる量 0.4〜0.6）と、上を 4.4〜7kHz で切ることの両方で子音が消えていた。
響きを 0.06〜0.10 に減らし、上を 10kHz まで残し、子音の帯（2〜5kHz）を 4dB 持ち上げる。テープらしさ（揺れ、自動の音量、150Hz から下が無い）は残す。
選んだテイクは前と同じ（使い方.md の表）。元の録音はリポジトリに入れない。
  python3 -I godot/sound/cut_tape_voice.py <音/収録_安達優菜 の場所>"""
import os, sys, numpy as np, soundfile as sf
from scipy.signal import butter, sosfilt
D = os.path.abspath(sys.argv[1]); H = os.path.dirname(os.path.abspath(__file__)) + "/"
s = open(D + "/作り方/切り分けと加工.py", encoding="utf-8").read()
ns = {"__file__": D + "/作り方/切り分けと加工.py"}
exec(compile(s[:s.index("\nfor n in range(1, 6):")].replace("OUT = sys.argv[1]", 'OUT = ""'), "cut", "exec"), ns)
SR, bp, room, loud, load = ns["SR"], ns["bp"], ns["room"], ns["loud"], ns["load"]
def tape(y, k, seed=3):
    y = room(y, 0.035, 0.06 + 0.02 * k, seed)
    y = bp(y, 140, 10000, order=2)
    y = y + 0.6 * sosfilt(butter(2, [2000, 5000], "bandpass", fs=SR, output="sos"), y)     # where s, t, k and h are
    t = np.arange(len(y)); r = np.random.default_rng(seed)
    dev = 0.0016 * SR * np.sin(2 * np.pi * 0.6 * t / SR + r.uniform(0, 6)) + 0.00012 * SR * np.sin(2 * np.pi * 7 * t / SR)
    y = np.interp(np.clip(t + dev - dev.min(), 0, len(y) - 1), t, y)
    n = int(0.02 * SR); e = np.sqrt(np.convolve(y * y, np.ones(n) / n, "same") + 1e-12)
    l = 20 * np.log10(e / np.abs(y).max() + 1e-9); g = np.where(l > -26, (-26 + (l + 26) / 2.5) - l, 0.0)
    return loud(y * 10 ** (g / 20), -16)
J = [("tape_natsuki%d" % n, "A%d_2_t1" % n, 0.8 if n < 3 else 0.3) for n in range(1, 6)] + [("tape_natsuki_hit_head", "B_head_1", 0.3), ("tape_natsuki_hit_head2", "B_head_3", 0.3), ("tape_natsuki_hit_body", "B_body_1", 0.3), ("tape_natsuki_down", "C_2", 0.3)]
def bands(y):
    p = np.abs(np.fft.rfft(y)) ** 2; f = np.fft.rfftfreq(len(y), 1 / SR); return [round(10 * np.log10(p[(f >= a) & (f < b)].sum() / p.sum() + 1e-9), 1) for a, b in ((150, 500), (500, 2000), (2000, 5000), (5000, 10000))]
for name, take, k in J:
    old = sf.read(H + name + ".wav")[0]; y = np.clip(tape(load(D + "/切り分け/" + take + ".wav"), k), -1, 1)
    print(name, take, "%.2f→%.2f s" % (len(old) / SR, len(y) / SR), "帯（150-500/500-2k/2k-5k/5k-10k dB）", bands(old), "→", bands(y))
    sf.write(H + name + ".wav", y, SR, subtype="PCM_16")
