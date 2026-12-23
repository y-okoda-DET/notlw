#!/bin/bash
# 書き出した pck の上に、いまのリポジトリのスクリプト（と刷りのシェーダー）を重ねた試し用のプロジェクトを作る。
#   bash godot/check/overlay.sh            → $WORK/overlay ができる
#   使い方：godot --path $WORK/overlay -- --basepack=<pck> （あとはいつもの引数）
#           house_shots.py なら PROJ=$WORK/overlay GARGS="--basepack=<pck>"、通しなら OV=1 bash godot/check/playthrough.sh <pck>
# スクリプトだけを変えたとき、書き出し直さずに確かめるための物。pck の中のスクリプトは書き出しで別の形になっていて、
# 同じ名前のファイルを置いても読まれないので、ov_ を付けた名前で置き、main.tscn に付け替える（NOTES.md「pck に重ねる」）。
# ユーザーに見せる画は、書き出した pck から撮る決まりのまま（これは途中の確認用）。
set -eu
. "$(dirname "$0")/../../blender/paths.sh"
O=$WORK/overlay; S=$REPO/godot
mkdir -p $O/shaders
sed 's#run/main_scene="res://main.tscn"#run/main_scene="res://boot.tscn"#' $S/project.godot | grep -v "locale/translations" > $O/project.godot
cp $S/check/trial/boot.tscn $O/
cp $S/shaders/*.gdshader $O/shaders/
rm -rf $O/story; cp -r $S/story $O/story   # 台本（スクリプトと同じく、いまのリポジトリの物）
rm -rf $O/sound; mkdir -p $O/sound; cp $S/sound/*.wav $S/sound/*.ogg $O/sound/   # ステップ E：仮の音（scripts/sound.gd）
rm -rf $O/lang; mkdir -p $O/lang; cp $S/lang/text.csv $S/lang/text.csv.import $O/lang/   # 2026-12-14: the table with its English (the pck's may be older)
[ -d $S/sound/voice ] && cp -r $S/sound/voice $O/sound/   # 2026-11-17 録った声（sound/voice/、第5章の真琴から）
cat > $O/boot.gd <<'GD'
extends Node
func _ready():
	var p := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--basepack="): p = a.substr(11)
	if not ProjectSettings.has_setting("ov_loaded"):
		print("BOOT pack ", p, " ", ProjectSettings.load_resource_pack(p, false)); ProjectSettings.set_setting("ov_loaded", true)
		for f in ["res://lang/text.ja.translation", "res://lang/text.en.translation"]:
			if ResourceLoader.exists(f): TranslationServer.add_translation(load(f))
	var m: Node = load("res://main.tscn").instantiate()
	m.set_script(load("res://ov_main.gd"))
	add_child(m)   # under this scene, so that the game's reload_current_scene comes back through here
GD
mkdir -p $O/ui; cp $S/ui/title_*.png $O/ui/ 2>/dev/null || true   # 2026-11-20 行きの車の題名（car.gd）
mkdir -p $O/props; cp $S/props/car_dash.glb $S/props/car_seat.glb $S/props/car_bench.glb $S/props/wristwatch.glb $S/props/moon.png $S/props/plank_even.jpg $O/props/ 2>/dev/null || true   # 2026-11-21 行きの車の中（ユーザーの Tripo：ダッシュボード、前の座席、後ろの座席）
# フォント（pck に無い新しい書体も試せるように。.import は Godot に作らせる）
mkdir -p $O/fonts; cp $S/fonts/*.ttf $S/fonts/*.ttf.import $O/fonts/ 2>/dev/null || true
N=$(cd $S/scripts && ls *.gd | sed 's/\.gd$//' | tr '\n' '|' | sed 's/|$//')
for f in $S/scripts/*.gd; do sed -E "s#res://scripts/($N)\.gd#res://ov_\1.gd#g" $f > $O/ov_$(basename $f); done
$GODOT --headless --path $O --import >/dev/null 2>&1 || true
echo $O
