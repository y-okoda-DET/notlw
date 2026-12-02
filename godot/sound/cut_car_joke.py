"""2026-12-02（ユーザー、試作310「ラジオからは『音楽の冗談』が途切れ途切れで流れているようにする。字幕もそれに合わせて直す」）
行きの車のラジオ（car_radio.wav）：ユーザーの打ち込みの Menuetto を AM の帯域（300〜3000Hz）に通し、山に入るにつれて
途切れる（ざらつきに沈む間が長くなっていく）。18秒、最後はざらつきだけで消える。
  python3 godot/sound/cut_car_joke.py   （ffmpeg と numpy だけ）"""
import os, subprocess, tempfile, wave
import numpy as np
SR = 48000
SRC = "/mnt/project-files/Mozart K.522 音楽の冗談 II. Menuetto.wav"
OUT = os.path.dirname(os.path.abspath(__file__)) + "/car_radio.wav"

def load(p):
    with tempfile.TemporaryDirectory() as d:
        w = d + "/a.wav"
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", p, "-ar", str(SR), "-ac", "1", "-af", "highpass=f=300,lowpass=f=3000,highpass=f=300,lowpass=f=3000", "-sample_fmt", "s16", w], check=True)
        with wave.open(w) as f: x = np.frombuffer(f.readframes(f.getnframes()), np.int16).astype(np.float32) / 32768
    return x

L = 18.0; n = int(L * SR)
mus = load(SRC)[:n]
mus = mus / (np.sqrt((mus ** 2).mean()) + 1e-9) * 0.12
rng = np.random.default_rng(522)
# static: white noise through the same band, with a crackle
st = rng.normal(0, 1, n).astype(np.float32)
with tempfile.TemporaryDirectory() as d:
    raw = d + "/n.wav"
    with wave.open(raw, "w") as f:
        f.setnchannels(1); f.setsampwidth(2); f.setframerate(SR); f.writeframes((np.clip(st * 0.2, -1, 1) * 32767).astype(np.int16).tobytes())
    st = load(raw)[:n]
st = st / (np.sqrt((st ** 2).mean()) + 1e-9) * 0.05
crk = (rng.random(n) < 0.0008) * rng.normal(0, 0.4, n)
# the signal's strength: clear for the first 3 s, then gaps that grow (the hills), out at 15 s
t = np.arange(n) / SR
g = np.ones(n)
cuts = [(3.4, 3.9), (4.6, 5.6), (6.6, 7.0), (7.7, 9.4), (10.2, 10.5), (11.0, 13.0), (13.6, 13.8), (14.3, 18.0)]
for a, b in cuts: g[(t >= a) & (t < b)] = 0.0
k = int(0.06 * SR); g = np.convolve(g, np.ones(k) / k, mode="same")   # 60 ms edges, not clicks
g *= np.clip(1.0 - (t - 2.0) / 16.0, 0.35, 1.0)                      # weaker as it goes up
wob = 1.0 + 0.25 * np.sin(2 * np.pi * 0.7 * t) * (t > 3)             # the fading in and out of a far station
y = mus * g * wob + st * (0.35 + 0.9 * (1.0 - g)) * np.clip((t - 1.0) / 2.0, 0.3, 1.0) + crk * (1.0 - g) * 0.3
fade = np.clip((L - t) / 2.5, 0, 1) * np.clip(t / 0.05, 0, 1); y *= fade
y = y / (np.abs(y).max() + 1e-9) * 0.7
with wave.open(OUT, "w") as f:
    f.setnchannels(1); f.setsampwidth(2); f.setframerate(SR); f.writeframes((y * 32767).astype(np.int16).tobytes())
print("wrote", OUT, L)
