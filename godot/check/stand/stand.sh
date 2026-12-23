#!/bin/bash
# 人の立ち位置の検査：通しを画面なしで回し、足もとの高さ・家具や車との食い込み・人どうしの重なりを1秒ごとに測る（中身は stand.gd、まとめは stand.py）
#   bash godot/check/stand/stand.sh <pck> <名前> [ゲームへの引数…]   → $WORK/stand/<名前>.log
set -u
. "$(dirname "$0")/../../../blender/paths.sh"
P=$1; N=$2; shift 2; mkdir -p $WORK/stand; HP=$(dirname $P)/RULES_house.pck
bash $REPO/godot/check/overlay.sh > /dev/null
O=$WORK/overlay_stand; rm -rf $O; cp -r $WORK/overlay $O; cp $REPO/godot/check/stand/stand.gd $O/stand.gd
printf '\tif not get_tree().root.has_node("Stand"):\n\t\tvar sn: Node = load("res://stand.gd").new(); sn.name = "Stand"; get_tree().root.add_child.call_deferred(sn)\n' >> $O/boot.gd
cd /tmp
timeout ${TMO:-5400} $GODOT --path $O --headless --fixed-fps 24 --quit-after 120000 -- --basepack=$P --housepack=$HP --demo --demoquit --frameclock "$@" > $WORK/stand/$N.log 2>&1
echo "== DONE $N $(grep -c '^STAND' $WORK/stand/$N.log)"
