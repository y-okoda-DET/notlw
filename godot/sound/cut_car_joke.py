"""2026-12-02（ユーザー、試作310「ラジオからは『音楽の冗談』が途切れ途切れで流れているようにする。字幕もそれに合わせて直す」）
行きの車のラジオ（car_radio.wav）：ユーザーの打ち込みの Menuetto を AM の帯域（300〜3000Hz）に通し、山に入るにつれて
途切れる（ざらつきに沈む間が長くなっていく）。18秒、最後はざらつきだけで消える。
2026-12-04（ユーザー、試作313「ラジオから流れる音楽は切れない。薄くノイズはかかっているが、聞こえるレベル。じゃないと、夏希が
車まで戻るシーンの説明がつかない」）：途切れをやめた。曲はずっと聞こえ、薄いざらつきが揺れるだけ。180秒の car_radio.ogg。
2026-12-05（ユーザー、試作315 #3「音声もうちょっとざらつかせて」）：ざらつきを倍ほどに、ぷつぷつを増やし、音を少し歪ませる（AM の受け）。
  python3 godot/sound/cut_car_joke.py   （ffmpeg と numpy だけ）"""
import os, subprocess, tempfile, wave
import numpy as np
SR = 48000
SRC = "/mnt/project-files/Mozart K.522 音楽の冗談 II. Menuetto.wav"
OUT = os.path.dirname(os.path.abspath(__file__)) + "/car_radio.ogg"

def load(p):
    with tempfile.TemporaryDirectory() as d:
        w = d + "/a.wav"
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", p, "-ar", str(SR), "-ac", "1", "-af", "highpass=f=300,lowpass=f=3000,highpass=f=300,lowpass=f=3000", "-sample_fmt", "s16", w], check=True)
        with wave.open(w) as f: x = np.frombuffer(f.readframes(f.getnframes()), np.int16).astype(np.float32) / 32768
    return x

L = 180.0; n = int(L * SR)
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
crk = (rng.random(n) < 0.0025) * rng.normal(0, 0.5, n)
# 試作313: the signal never goes. A far station: the static is always there under it, thin, and swells a little on the hills
t = np.arange(n) / SR
swell = 0.5 + 0.5 * np.sin(2 * np.pi * 0.05 * t) * np.sin(2 * np.pi * 0.013 * t + 1.0)
g = 0.85 + 0.15 * np.sin(2 * np.pi * 0.7 * t) * (t > 3)               # the fading in and out of a far station (never out)
y = np.tanh(mus * g * 2.6) / 2.6 + st * (0.7 + 0.5 * swell) + crk * 0.14   # 試作315: the music a little driven, more hiss and crackle
fade = np.clip((L - t) / 2.5, 0, 1) * np.clip(t / 0.05, 0, 1); y *= fade
y = y / (np.abs(y).max() + 1e-9) * 0.7
with tempfile.TemporaryDirectory() as d:
    w = d + "/o.wav"
    with wave.open(w, "w") as f:
        f.setnchannels(1); f.setsampwidth(2); f.setframerate(SR); f.writeframes((y * 32767).astype(np.int16).tobytes())
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", w, "-c:a", "libvorbis", "-q:a", "2", OUT], check=True)
print("wrote", OUT, L)
