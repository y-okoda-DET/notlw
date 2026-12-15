# 2026-12-14（やること一覧 2-27③）: every sound the game can play has something in it.
# door_close.wav was all zeros for weeks (the eight inner doors made no sound) and no check saw it.
# Decodes each wav/ogg under godot/sound (ffmpeg) and reports the ones whose peak is under -60 dBFS.
#   python3 godot/check/silent_check.py      → one line per silent file, and a last line "無音 N / 全部 M"
import glob, os, subprocess, sys
import numpy as np
root = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'sound')
fs = sorted(glob.glob(root + '/**/*.wav', recursive=True) + glob.glob(root + '/**/*.ogg', recursive=True))
bad = 0
for f in fs:
    if os.path.basename(f).startswith('radio_foreign'): continue   # not in the game (build.sh)
    r = subprocess.run(['ffmpeg', '-v', 'error', '-i', f, '-f', 's16le', '-ac', '1', '-'], capture_output=True)
    a = np.frombuffer(r.stdout, dtype=np.int16)
    peak = (np.abs(a.astype(np.int32)).max() / 32768.0) if a.size else 0.0
    if r.returncode != 0 or peak < 0.001:
        bad += 1; print('無音か読めない：%s（山 %.5f）' % (os.path.relpath(f, root), peak))
print('無音 %d / 全部 %d' % (bad, len(fs)))
