#!/bin/bash
# 腕・手が自分の体にめり込んでいないかの総点検（中身は sink.gd）。自動の通しを画面なしで回しながら1秒ごとに測る。通しの結果（台詞の数、失敗）も同じ log で見られる
#   bash godot/check/sink/sink.sh <pck> <名前> [ゲームへの引数…]   → $WORK/sink/<名前>.log と、続いている所をまとめた <名前>.txt
set -u
. "$(dirname "$0")/../../../blender/paths.sh"
P=$1; N=$2; shift 2; mkdir -p $WORK/sink; HP=$(dirname $P)/RULES_house.pck
WORK=$WORK/sink/w_$N bash -c "mkdir -p \$WORK; bash $REPO/godot/check/overlay.sh" > /dev/null
O=$WORK/sink/w_$N/overlay; cp $REPO/godot/check/sink/sink.gd $O/sink.gd
printf '\tif not get_tree().root.has_node("Sink"):\n\t\tvar sn: Node = load("res://sink.gd").new(); sn.name = "Sink"; get_tree().root.add_child.call_deferred(sn)\n' >> $O/boot.gd
cd /tmp
timeout ${TMO:-5400} $GODOT --path $O --headless --fixed-fps 24 --quit-after ${QA:-120000} -- --basepack=$P --housepack=$HP --demo --demoquit --frameclock "$@" > $WORK/sink/$N.log 2>&1
python3 $REPO/godot/check/sink/sink.py $WORK/sink/$N.log > $WORK/sink/$N.txt; tail -60 $WORK/sink/$N.txt
echo "== DONE $N fail=$(grep -c 'DEMO FAIL' $WORK/sink/$N.log) err=$(grep -c 'SCRIPT ERROR' $WORK/sink/$N.log) $(grep 'DEMO DONE' $WORK/sink/$N.log | tail -1)"
