#!/bin/bash
# 遊びの流れの自動の通し：第1章の頭から、停電、発電機、ラジオ、窓の板、23時の扉の終わりのカードまで（story.gd・door.gd の --demo）。
#   bash godot/check/playthrough.sh <pck>          画面なしで通す（1分ほど）。最後の行が「通し ○」か「通し ×」
#   bash godot/check/playthrough.sh <pck> movie    同じ通しを動画にする（640x360、6コマ／秒、外の杉なし。GPU なしで3時間前後。FPS= LITE= FRAMES= で変えられる）
#   OV=1 を付けると、pck の上にいまのリポジトリのスクリプトを重ねて通す（書き出し直す前の確認。overlay.sh）
#   GARGS="--lang=en" で英語の画面のまま通す（2026-12-30）
#   出力：$WORK/check/通し.log（全部）、通し_台詞.txt（出た台詞を順に）、通し.mp4（movie のとき）
# × のときは、通し.log の DEMO FAIL の行に、どの手順で何ができなかったかが出る（歩いて行けない、手が届かない、話が進まない）。
set -u
. "$(dirname "$0")/../../blender/paths.sh"
P=$1; MODE=${2:-}; O=$WORK/check; mkdir -p $O; L=$O/通し.log
HP=$(dirname $P)/RULES_house.pck; [ -f "$HP" ] && HP="--housepack=$HP" || HP=
if [ -n "${OV:-}" ]; then bash "$(dirname "$0")/overlay.sh" > /dev/null; [ -n "${OVX:-}" ] && cp -r "$OVX"/props "$OVX"/.godot $WORK/overlay/; BASE="--path $WORK/overlay"; UA="--basepack=$P"; else BASE="--main-pack $P"; UA=; fi
cd /tmp
if [ "$MODE" = movie ]; then
  RES=${RES:-640x360}; rm -f $O/通し.avi
  timeout 14400 xvfb-run -a -s "-screen 0 ${RES}x24" $GODOT $BASE --windowed --resolution $RES --write-movie $O/通し.avi --fixed-fps ${FPS:-6} --quit-after ${FRAMES:-3400} -- $UA $HP --demo --demoquit --mfps=${FPS:-6} --lite=${LITE:-t} > $L 2>&1
  ffmpeg -y -loglevel error -i $O/通し.avi -c:v libx264 -crf 23 -pix_fmt yuv420p $O/通し.mp4 && rm -f $O/通し.avi
else
  timeout 5400 $GODOT $BASE --headless --fixed-fps 24 --quit-after 120000 -- $UA $HP --demo --demoquit --frameclock ${GARGS:-} > $L 2>&1
fi
grep "^SAY " $L | sed 's/^SAY //' > $O/通し_台詞.txt
F=$(grep -c "DEMO FAIL" $L); E=$(grep -c "SCRIPT ERROR" $L)
# 試作309: 手で打つ板打ち（窓3つで 200 秒ほど）が入り、90000 コマ（3750 秒）では第11章の再生の途中で切れた。120000 に
# 試作281: 最後（第11章の再生）の DEMO DONE だけを見る。証言一の「DEMO DONE interview」で ○ にしていて、第8章で止まったのを見逃した
D=$(grep "DEMO DONE.*ch11" $L | tail -1)
if [ -n "$D" ] && [ "$F" = 0 ] && [ "$E" = 0 ]; then echo "通し ○（$(grep -c . $O/通し_台詞.txt) 行、$(echo "$D" | sed 's/DEMO DONE //')）"; exit 0; fi
grep "DEMO FAIL\|SCRIPT ERROR" $L | head -20
echo "通し ×（最後まで行った：$([ -n "$D" ] && echo はい || echo "いいえ、最後の台詞：$(tail -1 $O/通し_台詞.txt)")、できなかった手順 $F、スクリプトのエラー $E）"; exit 1
