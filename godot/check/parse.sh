#!/bin/bash
# scripts/*.gd がぜんぶ読めるか（文法）だけを見る（1分ほど。画も pck もいらない）。長い撮影や通しの前に回す
#   bash godot/check/parse.sh   → 「文法 ○」か、読めなかったファイルと行
. "$(dirname "$0")/../../blender/paths.sh"
O=$WORK/parse; rm -rf $O; mkdir -p $O; cp -r $REPO/godot/scripts $O/scripts; mkdir -p $O/shaders; cp $REPO/godot/shaders/* $O/shaders/ 2>/dev/null
cp $REPO/godot/check/snap.gd $O/scripts/zz_snap.gd   # (2026-12-29: its own mistake cost a queue of stills)
printf 'config_version=5\n[application]\nconfig/name="parse"\n' > $O/project.godot
cat > $O/p.gd <<'G'
extends SceneTree
func _init():
	for f in DirAccess.get_files_at("res://scripts"): if f.ends_with(".gd"): load("res://scripts/" + f)
	quit()
G
timeout 100 $GODOT --headless --path $O -s res://p.gd > $O/log.txt 2>&1
if grep -q "Parse Error\|Compile Error" $O/log.txt; then grep -A1 "Parse Error\|Compile Error" $O/log.txt; echo "文法 ×"; exit 1; fi; echo "文法 ○"
