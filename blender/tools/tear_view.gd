# 服や体の .glb を青い背景で見る（使い方は NOTES.md 2026-12-22）
extends SceneTree
# -- glb out times az,az.. height dist fov
var a: PackedStringArray
func _init(): _go.call_deferred()
func _go():
	a = OS.get_cmdline_user_args()
	var r := Node3D.new(); root.add_child(r); root.size = Vector2i(700, 700)
	var n
	if a[0].begins_with("res://assets//"):
		var gd := GLTFDocument.new(); var gs := GLTFState.new(); gd.append_from_file(a[0].trim_prefix("res://assets/"), gs); n = gd.generate_scene(gs)
	else: n = (load(a[0]) as PackedScene).instantiate()
	r.add_child(n)
	for m in n.find_children("*","MeshInstance3D",true,false):
		if m.get("skin") == null: m.visible = false
	var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(.25,.35,.5); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color.WHITE; e.ambient_light_energy = .45; we.environment = e; r.add_child(we)
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-40, 50, 0); l.shadow_enabled = true; r.add_child(l)
	var cam := Camera3D.new(); r.add_child(cam); cam.fov = float(a[6]); cam.current = true
	var ap: AnimationPlayer = n.find_children("*","AnimationPlayer",true,false)[0]
	var sk: Skeleton3D = n.find_children("*","Skeleton3D",true,false)[0]
	var an := ap.get_animation_list()[0]; ap.play(an); ap.speed_scale = 0
	for t in a[2].split(","):
		ap.seek(float(t), true); await process_frame
		var c0: Vector3 = (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("spine_03"))).origin; c0.y += float(a[4])
		for z in a[3].split(","):
			var q := deg_to_rad(float(z)); cam.position = c0 + Vector3(sin(q), 0.1, cos(q)) * float(a[5]); cam.look_at(c0)
			l.rotation = Vector3(-0.7, q + 0.7, 0)
			await process_frame; await process_frame
			root.get_texture().get_image().save_png("%s_t%s_%s.png" % [a[1], t, z])
	quit()
