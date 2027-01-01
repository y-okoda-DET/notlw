#!/bin/bash
# 人物の体の確認（2027-01-01）：contact.sh と同じ通しで、撮るたびに人の骨を測り body.tsv に書く。印の付いた人は --cwho で横からも撮る。
#   bash godot/check/body/body.sh <pck のフォルダ> [名前] [ゲームへの引数…]   → $WORK/body/<名前>/
#   そのあと python3 godot/check/body/sheet.py $WORK/body/<名前> <出力フォルダ>
set -u
. "$(dirname "$0")/../../../blender/paths.sh"
P=$(realpath $1); N=${2:-contact}; shift 2 || shift $#
OUT=$WORK/body/$N; mkdir -p $OUT; rm -f $OUT/*.png $OUT/shots.tsv
bash $REPO/godot/check/overlay.sh > /dev/null
O=$WORK/overlay
cp $REPO/godot/check/body/body.gd $O/contact.gd
python3 - "$O/boot.gd" <<'PY'
import sys; p=sys.argv[1]; s=open(p).read()
if "contact.gd" not in s:
    s=s.rstrip("\n")+"\n\tif not get_tree().root.has_node(\"Contact\") and \" \".join(OS.get_cmdline_user_args()).contains(\"--contact=\"):\n\t\tvar cn: Node = load(\"res://contact.gd\").new(); cn.name = \"Contact\"; get_tree().root.add_child.call_deferred(cn)\n"
open(p,'w').write(s)
PY
# --cfast のとき、main.gd の --frameclock の時計をコマ数でなく積み上げた dt にする（PV の patch_main.py と同じ。ゲームの本体は触らない）
python3 - "$O/ov_main.gd" <<'PY'
import sys, re; p=sys.argv[1]; s=open(p).read()
old='if Engine.get_write_movie_path() != "" or ARGS.has("frameclock"): t = float(Engine.get_process_frames() - f0) / float(ARGS.get("mfps", 24.0))'
if '_pv_clk' not in s:
    assert old in s, 'frameclock line not found'
    s=s.replace(old,'if Engine.get_write_movie_path() != "" or ARGS.has("frameclock"): _pv_clk += dt; t = _pv_clk',1)
    s=re.sub(r'^(extends [^\n]*\n)', r'\1var _pv_clk := 0.0\n', s, count=1, flags=re.M)
open(p,'w').write(s)
PY
cd /tmp
timeout ${TMO:-14400} xvfb-run -a -s "-screen 0 ${RES:-1280x720}x24" $GODOT --path $O --windowed --resolution ${RES:-1280x720} --fixed-fps 24 --quit-after ${QA:-150000} -- \
  --basepack=$P/RULES.pck --housepack=$P/RULES_house.pck --demo --demoquit --frameclock --contact=$OUT --cevery=${CEVERY:-3} --cfast=${CFAST:-1} --cstill=${CSTILL:-12} "$@" > $WORK/body/$N.log 2>&1
echo "撮った枚数 $(ls $OUT/*.png 2>/dev/null | wc -l)、通しの最後：$(grep -a 'DEMO DONE' $WORK/body/$N.log | tail -1)、エラー $(grep -ac 'SCRIPT ERROR' $WORK/body/$N.log)"
echo "== DONE $N"
