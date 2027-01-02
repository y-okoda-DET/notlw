#!/bin/bash
# 試作を1本作る：bash blender/build.sh 18
#   夜・夕方を書き出し（光の焼き込みあり）→ Godot 取り込み（テクスチャ 2048 に制限）→ VoxelGI の焼き込み →
#   Windows 版 → はじめにNN.txt を入れて zip。必ず run_in_background と長い timeout で走らせ、
#   終わったら $WORK/buildNN.log の最後が "== DONE" か、途中に "_FAIL" がないかを見る。
#   はじめにNN.txt は先に $BUILD/hajimeniNN.txt として書いておく（前の版を写して「前回からの変更」を書き換える）。
#
# 変わった所だけ作り直す（docs/手順_作り直し.md）：
#   光の焼き込み（Cycles）と VoxelGI の焼き込みは、焼く直前の中身のハッシュが前回と同じなら前の結果を使う
#   （$WORK/cache）。ログに「cache hit」と出る。中身が1つでも違えば焼き直すので、配布用にもそのまま使える。
#   FAST=1 bash blender/build.sh 18 … 確認用の速い書き出し。人物や光だけが変わったときは、同じ形の家で焼いた
#     前の光を使う（ログに LM_STALE。配布しない）。zip は作らない。ユーザーが OK を出したら FAST なしで作り直す。
#   FAST=1 SCENES=night … 直した場面だけ書き出す（もう片方は前回の書き出しのまま）。chars.py や prep のように
#     両方の場面に効く直しでは使わない。
#   途中で止まったときは、同じコマンドをもう一度走らせれば、焼き込みは済んだ所から使い回される。
set -u
. "$(dirname "$0")/paths.sh"
N=$1; FAST=${FAST:-}; W=$WORK; mkdir -p $W $BUILD; L=$W/build$N.log
G=$GODOT
SCENES=${SCENES:-night dusk house}
[ -z "$FAST" ] && SCENES="night dusk house"   # 配布用はいつも全部（house：段階2の家まるごと、6つの時刻）
echo "== start $(date +%T)${FAST:+ (FAST: $SCENES)}" > $L
cd $KF
if [[ " $SCENES " == *" night "* ]]; then
  echo "== night $(date +%T)" >> $L
  FAST=$FAST python3 export_godot.py > $W/export${N}n.log 2>&1 || { echo NIGHT_FAIL >> $L; exit 1; }
  grep -E "^lightmap|^LM_STALE" $W/export${N}n.log | sed 's/^/  night /' >> $L
  python3 denoise_lm.py -- $RULES/assets/lightmap.exr >> $W/export${N}n.log 2>&1
fi
if [[ " $SCENES " == *" dusk "* ]]; then
  echo "== dusk $(date +%T)" >> $L
  FAST=$FAST python3 export_dusk.py > $W/export${N}d.log 2>&1 || { echo DUSK_FAIL >> $L; exit 1; }
  grep -E "^lightmap|^LM_STALE" $W/export${N}d.log | sed 's/^/  dusk /' >> $L
  python3 denoise_lm.py -- $RULES/assets/dusk/lightmap.exr >> $W/export${N}d.log 2>&1
  python3 export_t20.py >> $W/export${N}d.log 2>&1 || { echo T20_FAIL >> $L; exit 1; }   # 試作91: the people of 第2章 at 20:00 (movement only)
  python3 export_walk.py >> $W/export${N}d.log 2>&1 || { echo WALK_FAIL >> $L; exit 1; }   # 試作92: the walk, the stairs and the turns (Mixamo, 段階2/mixamo/) on the four
  python3 export_zwalk.py >> $W/export${N}d.log 2>&1 || { echo ZWALK_FAIL >> $L; exit 1; }   # 試作297: 第4章の夏希のゾンビ歩き（段階2/mixamo/zombie_pack/、ユーザーの Mixamo）
  python3 export_talk.py >> $W/export${N}d.log 2>&1 || { echo TALK_FAIL >> $L; exit 1; }   # 2026-11-14: standing, sitting, talking, crouching (Mixamo) on the four
  python3 export_ch7.py >> $W/export${N}d.log 2>&1 || { echo CH7_FAIL >> $L; exit 1; }   # 2026-11-19 第7章: Mio's body and walk (assets/dusk/mio*)
  PEOPLE=1 python3 export_ch7.py >> $W/export${N}d.log 2>&1 || { echo CH7P_FAIL >> $L; exit 1; }   # 第7章 only: the four's clips (<k>_c7)
  python3 interview/export_interview.py >> $W/export${N}d.log 2>&1 || { echo INTERVIEW_FAIL >> $L; exit 1; }   # 2026-11-19 証言 一〜三: the room and the five (assets/interview/)
fi
if [[ " $SCENES " == *" house "* ]]; then
  echo "== house $(date +%T)" >> $L
  python3 wear_tex.py > $W/wear${N}.log 2>&1   # 段階2 使い込みの跡の画像（godot/assets は git に入らない）
  FAST=$FAST python3 export_house.py > $W/export${N}h.log 2>&1 || { echo HOUSE_FAIL >> $L; exit 1; }
  grep -E "^lightmap .*(baked|hit)" $W/export${N}h.log | sed 's/^/  house /' >> $L
  for t in $(python3 -c "import times; print(' '.join(times.TIMES))"); do LM_IDS=$W/lm_ids_house.npy python3 denoise_lm.py -- $RULES/assets/house/$t/lightmap.exr >> $W/export${N}h.log 2>&1; done
fi
[ "$SCENES" != "night dusk house" ] && echo "  書き出さなかった場面は前回のまま（FAST だけ。送る前は FAST なしで両方）" >> $L
# 2026-12-22 服の裂け：縫い目のすき間、夏希と桐生の脇、真琴の襟の切れ端（直した .glb には印が付き、二度は直さない）
python3 mend_cloth.py > $W/cloth${N}.log 2>&1; grep -q "^CLOTH_OK" $W/cloth${N}.log || { echo CLOTH_FAIL >> $L; exit 1; }
python3 mend_skin.py > $W/skin${N}.log 2>&1; grep -q "^SKIN_OK" $W/skin${N}.log || { echo SKIN_FAIL >> $L; exit 1; }   # 2026-12-23: 首と顔の肌の色、澪の髪の束
python3 mend_neck.py > $W/neck${N}.log 2>&1; grep -q "^NECK_OK" $W/neck${N}.log || { echo NECK_FAIL >> $L; exit 1; }   # 2026-12-23: 大河と夏希の首の継ぎ目のすき間
python3 mend_norm.py > $W/norm${N}.log 2>&1; grep -q "^NORM_OK" $W/norm${N}.log || { echo NORM_FAIL >> $L; exit 1; }   # 2026-12-23: 服と手の黒いひび（面の向きの乱れ）
python3 mend_arm.py > $W/arm${N}.log 2>&1; grep -q "^ARM_OK" $W/arm${N}.log || { echo ARM_FAIL >> $L; exit 1; }   # 2027-01-02: 真琴の袖と胴のつながり（腕を前へ出すと裂けた）
# 人体の構造の確認（顔・つま先の向き、ひじ・ひざの曲がる向き、前腕のねじれ）。NG なら止める
python3 anatomy.py > $W/anatomy${N}.log 2>&1; tail -1 $W/anatomy${N}.log >> $L
grep -q "^ANATOMY_OK" $W/anatomy${N}.log || { grep "NG" $W/anatomy${N}.log >> $L; echo ANATOMY_FAIL >> $L; exit 1; }
echo "== godot $(date +%T)" >> $L
cd $RULES
# glb から取り出された画像（env_<hash>_a/_n.png）のうち、今の env.glb が使わない古い物を消す（残すと pck に入る）
python3 - <<'PY'
import json, struct, os, glob
for d in ('assets', 'assets/dusk', 'assets/house'):
    g = d + '/env.glb'
    if not os.path.exists(g): continue
    b = open(g, 'rb').read(); n = struct.unpack('<I', b[12:16])[0]
    ims = json.loads(b[20:20 + n]).get('images', [])
    used = {i.get('name') for i in ims} | {f"{i.get('name')}_{k}" for k, i in enumerate(ims)}   # 同じ名前の画像が2つあると、Godot は2つ目を <名前>_<番号> で取り出す（試作97：消してしまい、家が読めなかった）
    for f in glob.glob(d + '/env_*.png'):
        if os.path.basename(f)[4:-4] not in used:
            for x in (f, f + '.import'):
                if os.path.exists(x): os.remove(x)
PY
$G --headless --path . --import > /dev/null 2>&1
for f in $(grep -l "size_limit=0" assets/*.import assets/dusk/*.import assets/house/*.import assets/faces/*.import 2>/dev/null | grep -v exr); do sed -i 's/size_limit=0/size_limit=2048/' $f; done
# 家と外の画像は WebP の非可逆（品質 0.85）で持つ。可逆のままだと外の画像だけで zip の上限 400MiB を超える
for f in $(grep -l "compress/mode=0" assets/env_*.png.import assets/dusk/env_*.png.import assets/house/env_*.png.import 2>/dev/null); do sed -i 's/compress\/mode=0/compress\/mode=1/; s/compress\/lossy_quality=0.7/compress\/lossy_quality=0.85/' $f; done
# ライトマップ（EXR）は BC6H（VRAM 圧縮の HDR、高品質）で持つ。無圧縮だと家の6時刻だけで 300MB、夜の 4096 で 200MB あり、
# zip が上限の 400MiB を超えた（試作45）。なめらかな明るさだけの画なので BC6H にした（前後の見比べは NOTES.md）
for f in $(grep -l "compress/mode=0" assets/lightmap.exr.import assets/dusk/lightmap.exr.import assets/house/*/lightmap.exr.import 2>/dev/null); do sed -i 's/compress\/mode=0/compress\/mode=2/; s/compress\/high_quality=false/compress\/high_quality=true/' $f; done
$G --headless --path . --import > /dev/null 2>&1
# 2026-11-14: the talk clips as animation libraries (<k>_talk.res; main.gd _talk_anims)
$G --headless --path . -s res://check/talk_lib.gd >> $W/export${N}d.log 2>&1
$G --headless --path . -s res://check/ch7_lib.gd >> $W/export${N}d.log 2>&1   # 第7章: mio_talk.res, <k>_c7.res
# VoxelGI：焼くのは家（env）だけ。家・光・場面の設定・Godot のスクリプトとシェーダーが前回と同じなら前の gi.res を使う
GIS="night dusk"; [ -f assets/house/scene.json ] && GIS="$GIS $(cd $KF && python3 -c "import times; print(' '.join('house:' + t for t in times.TIMES))")"
for sc in $GIS; do
  A=assets; [ $sc = dusk ] && A=assets/dusk
  TM=""; if [[ $sc == house:* ]]; then TM=${sc#house:}; A=assets/house/$TM; fi
  SC=${sc%%:*}
  E=$A; [ -n "$TM" ] && E=assets/house
  K=$( { for f in $E/env.glb $A/lightmap.exr $A/lights.json $E/scene.json project.godot $(ls *.tscn scripts/*.gd shaders/* 2>/dev/null | sort); do sha256sum $f; done; $G --version; } | sha256sum | cut -c1-24)
  C=$W/cache/gi/${sc/:/-}-$K.res
  if [ -f $C ]; then cp $C $A/gi.res; echo "  $sc gi: cache hit $K" >> $L
  else
    timeout 1800 xvfb-run -a -s "-screen 0 960x540x24" $G --path . --windowed --resolution 960x540 -- --bake-gi --scene=$SC ${TM:+--time=$TM} > /dev/null 2>&1
    S=$(stat -c %s $A/gi.res 2>/dev/null || echo 0)
    if [ $S -gt 100000 ]; then mkdir -p $W/cache/gi; cp $A/gi.res $C; ls -t $W/cache/gi/${sc/:/-}-*.res | tail -n +5 | xargs -r rm; echo "  $sc gi: baked $K ($S bytes)" >> $L
    else echo "GI_FAIL $sc gi.res $S bytes (Vulkan がない？ SETUP.md 3)" >> $L; exit 1; fi
  fi
done
sed -i -E "s#RULES_proto[0-9]+/RULES.exe#RULES_proto$N/RULES.exe#" export_presets.cfg
echo "$N" > version.txt   # 2-20: shown small in the settings corner and printed to the log (main.gd VERSION). Not committed
D=$BUILD/RULES_proto$N; rm -rf $D; mkdir -p $D
echo "== export $(date +%T)" >> $L
# 配布の版（FAST なし）は pck を2つに分ける：本体（物語の場面）RULES.pck と、家まるごと RULES_house.pck（main.gd _house_pack）。
# 1つだと zip が 400MiB を超えた（試作54、526MiB。決定事項 2026-11-04）。FAST の確認用は1つのまま（house_shots.py・check.sh がそのまま使える）
SPLIT=; [ -z "$FAST" ] && [ -f assets/house/scene.json ] && SPLIT=1
python3 - "$SPLIT" <<'PY'
import sys, glob, re
split = sys.argv[1] == '1'
p = 'export_presets.cfg'; s = open(p).read()
s = re.sub(r'\n\[preset\.[12]\].*', '', s, flags=re.S).rstrip('\n') + '\n'
# 2026-12-14（やること一覧 2-23）: the foreign station's two voices are not in the game (they cannot be given out)
# 2026-12-14（2-20）: the name a player sees is the title; the build number goes in as version.txt (title/pause corner, log)
s = re.sub(r'application/product_name="[^"]*"', 'application/product_name="Night of the Living Witness"', s, count=1)
s = re.sub(r'include_filter="([^"]*)"', lambda m: 'include_filter="%s"' % (m.group(1) if 'version.txt' in m.group(1) else m.group(1) + ', version.txt'), s, count=1)
s = re.sub(r'exclude_filter="[^"]*"', 'exclude_filter="scripts/dbg*.gd, sound/radio_foreign*' + (', assets/house/*, assets/interview/*' if split else '') + '"', s, count=1)
if split:
    files = sorted({f[:-7] for f in glob.glob('assets/house/**/*.import', recursive=True)} | set(glob.glob('assets/house/**/*.res', recursive=True)))
    s += ('\n[preset.1]\n\nname="House"\nplatform="Windows Desktop"\nrunnable=false\ndedicated_server=false\ncustom_features=""\n'
          'export_filter="resources"\nexport_files=PackedStringArray(' + ', '.join('"res://%s"' % f for f in files) + ')\n'
          'include_filter="assets/house/*.json"\nexclude_filter=""\nexport_path=""\nencryption_include_filters=""\nencryption_exclude_filters=""\n'
          'encrypt_pck=false\nencrypt_directory=false\n\n[preset.1.options]\n\ntexture_format/s3tc_bptc=true\ntexture_format/etc2_astc=false\n'
          'binary_format/architecture="x86_64"\n')
    # 試作231: the interview room (証言 一〜三, assets/interview) is a third pack, RULES_iv.pck (main.gd _house_pack): with it the body's zip was 521MiB
    iv = sorted({f[:-7] for f in glob.glob('assets/interview/**/*.import', recursive=True)} | set(glob.glob('assets/interview/**/*.res', recursive=True)))
    s += ('\n[preset.2]\n\nname="Interview"\nplatform="Windows Desktop"\nrunnable=false\ndedicated_server=false\ncustom_features=""\n'
          'export_filter="resources"\nexport_files=PackedStringArray(' + ', '.join('"res://%s"' % f for f in iv) + ')\n'
          'include_filter="assets/interview/*.json"\nexclude_filter=""\nexport_path=""\nencryption_include_filters=""\nencryption_exclude_filters=""\n'
          'encrypt_pck=false\nencrypt_directory=false\n\n[preset.2.options]\n\ntexture_format/s3tc_bptc=true\ntexture_format/etc2_astc=false\n'
          'binary_format/architecture="x86_64"\n')
open(p, 'w').write(s)
PY
$G --headless --path . --export-release "Windows Desktop" $D/RULES.exe > $W/export${N}w.log 2>&1
[ -f $D/RULES.pck ] || { echo EXPORT_FAIL >> $L; exit 1; }
if [ -n "$SPLIT" ]; then
  $G --headless --path . --export-pack "House" $D/RULES_house.pck >> $W/export${N}w.log 2>&1
  [ -f $D/RULES_house.pck ] || { echo EXPORT_HOUSE_FAIL >> $L; exit 1; }
  $G --headless --path . --export-pack "Interview" $D/RULES_iv.pck >> $W/export${N}w.log 2>&1
  [ -f $D/RULES_iv.pck ] || { echo EXPORT_IV_FAIL >> $L; exit 1; }
fi
# 2026-12-28: 中身が同じファイルを1つにまとめる（本体の pck で 80MB。画質は変わらない）
python3 $KF/dedupe_pck.py $D/*.pck >> $L 2>&1 || { echo DEDUPE_FAIL >> $L; exit 1; }
if [ -n "$FAST" ]; then
  echo "FAST（確認用。配布しない。zip なし）" >> $L
else
  [ -d $RULES/fonts/LICENSES ] && cp -r $RULES/fonts/LICENSES $D/フォントのライセンス   # OFL の本文（フォントのスレッド、2026-11-11）
  if [ -f $BUILD/hajimeni$N.txt ]; then cp $BUILD/hajimeni$N.txt $D/はじめに.txt; else echo "NO_HAJIMENI (zip にはじめにが入っていない)" >> $L; fi
  # zip も2つ：本体（RULES.exe・RULES.pck・はじめに）と家（RULES_house.pck）。同じフォルダに展開してもらう
  # 試作231 から3つ目：証言の部屋（RULES_iv.pck）
  cd $BUILD && rm -f RULES_proto$N.zip RULES_proto${N}_house.zip RULES_proto${N}_iv.zip
  zip -qr RULES_proto$N.zip RULES_proto$N -x "RULES_proto$N/RULES_house.pck" "RULES_proto$N/RULES_iv.pck"
  [ -f $D/RULES_house.pck ] && zip -qr RULES_proto${N}_house.zip RULES_proto$N/RULES_house.pck
  [ -f $D/RULES_iv.pck ] && zip -qr RULES_proto${N}_iv.zip RULES_proto$N/RULES_iv.pck
  # 2026-12-14（やること一覧 2-19・2-20）: the one zip for the judges (and Steam later): one folder, names in letters only,
  # the title's name on the exe and its packs (main.gd _house_pack finds <exe name>_house.pck / _iv.pck), README.txt and
  # LICENSES (Godot's MIT text, the fonts' OFL). The user still gets the three zips above (決定事項 2026-11-04)
  T=NightOfTheLivingWitness; TD=$BUILD/one$N/$T; rm -rf $BUILD/one$N; mkdir -p $TD/LICENSES
  ln $D/RULES.exe $TD/$T.exe; ln $D/RULES.pck $TD/$T.pck
  [ -f $D/RULES_house.pck ] && ln $D/RULES_house.pck $TD/${T}_house.pck
  [ -f $D/RULES_iv.pck ] && ln $D/RULES_iv.pck $TD/${T}_iv.pck
  cp $KF/dist/LICENSES/* $TD/LICENSES/; [ -d $RULES/fonts/LICENSES ] && cp $RULES/fonts/LICENSES/* $TD/LICENSES/
  if [ -f $BUILD/readme$N.txt ]; then cp $BUILD/readme$N.txt $TD/README.txt; else cp $KF/dist/README.txt $TD/README.txt; echo "README_DEFAULT (blender/dist/README.txt)" >> $L; fi
  rm -f $BUILD/${T}_build$N.zip; (cd $BUILD/one$N && zip -qr $BUILD/${T}_build$N.zip $T)
  ls -la $D $BUILD/RULES_proto$N*.zip >> $L
  ls -la $TD $BUILD/${T}_build$N.zip >> $L
  for z in $BUILD/RULES_proto$N.zip $BUILD/RULES_proto${N}_house.zip $BUILD/RULES_proto${N}_iv.zip; do
    [ -f $z ] || continue; S=$(stat -c %s $z); [ $S -gt 419430400 ] && echo "ZIP_OVER_400MiB $z $S" >> $L
  done
fi
echo "== DONE $(date +%T)" >> $L
