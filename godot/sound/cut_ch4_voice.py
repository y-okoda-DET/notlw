"""第4章のうめき声（安達優菜さん、うめき声として録った E と、殴られる B）のこもらせ方を弱める（2026-12-28、ユーザー「うめき声、もう少し崩れを弱くできる？」）。
前：750Hz から上を切り、部屋の響きを 0.35 混ぜる。今：1400Hz まで残し、響きは 0.22。テイクと大きさ（-18 LUFS）は同じ。元の録音はリポジトリに入れない。
  python3 -I godot/sound/cut_ch4_voice.py <音/収録_安達優菜 の場所> <出力>"""
import os, sys, numpy as np, soundfile as sf
D = os.path.abspath(sys.argv[1]); O = os.path.abspath(sys.argv[2])
s = open(D + "/作り方/切り分けと加工.py", encoding="utf-8").read()
ns = {"__file__": D + "/作り方/切り分けと加工.py"}
exec(compile(s[:s.index("\nfor n in range(1, 6):")].replace("OUT = sys.argv[1]", 'OUT = ""'), "cut", "exec"), ns)
SR, bp, room, loud, load = ns["SR"], ns["bp"], ns["room"], ns["loud"], ns["load"]
def soft(y): return room(bp(y, 90, 1400, order=3), 0.05, 0.22, 4)
for name, take in (("ch4_natsuki1", "E1_t1"), ("ch4_natsuki2", "E2_t1"), ("ch4_natsuki3", "E3_t1"), ("ch4_natsuki4", "E4_t2"), ("ch4_natsuki5", "E5_t1"),
                   ("ch4_natsuki_hit_head", "B_head_1"), ("ch4_natsuki_hit_head2", "B_head_3"), ("ch4_natsuki_hit_body", "B_body_1")):
    sf.write(f"{O}/{name}.wav", np.clip(loud(soft(load(f"{D}/切り分け/{take}.wav")), -18), -1, 1), SR, subtype="PCM_16"); print(name, take)
