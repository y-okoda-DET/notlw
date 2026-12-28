# 夏希の体2つ（夕方・夜）の、服の色と置き場所を pck から書き出す。make.py の元（README は make.py の頭）
extends SceneTree
func _init():
	for p in ["RULES.pck","RULES_house.pck"]: ProjectSettings.load_resource_pack("/home/claude/work/r380/pck/"+p)
	for k in [["dusk","res://assets/dusk/natsuki.glb"],["night","res://assets/natsuki.glb"]]:
		var n=(load(k[1]) as PackedScene).instantiate()
		for sk: Skeleton3D in n.find_children("*","Skeleton3D",true,false):
			for b in sk.get_bone_count(): print("BONE ",k[0]," ",sk.get_bone_name(b)," ",sk.get_bone_global_rest(b).origin)
		for mi: MeshInstance3D in n.find_children("*","MeshInstance3D",true,false):
			for si in mi.mesh.get_surface_count():
				var m=mi.get_active_material(si); var a=mi.mesh.surface_get_arrays(si)
				print("MESH ",k[0]," ",mi.name," ",si," ",a[0].size()," ",m, " ", (m as BaseMaterial3D).albedo_texture.resource_path if m is BaseMaterial3D and m.albedo_texture else "", " ", (m as BaseMaterial3D).albedo_color if m is BaseMaterial3D else "", " skin ", mi.skin.get_bind_count() if mi.skin else -1)
				if String(mi.name).ends_with("_body"):
					var sk0: Skeleton3D = mi.get_node(mi.skeleton)
					for bi in [0,10,20]:
						var bn = mi.skin.get_bind_name(bi); var bx = sk0.find_bone(bn) if bn != "" else mi.skin.get_bind_bone(bi)
						print("MESHXF ",k[0]," ",bn," ",sk0.get_bone_global_rest(bx)*mi.skin.get_bind_pose(bi), " pose ", sk0.get_bone_global_pose(bx)*mi.skin.get_bind_pose(bi))
					var bb=mi.mesh.get_aabb(); print("MESHBB ",bb)
					var f=FileAccess.open("/tmp/kn/%s_%d.bin"%[k[0],si],FileAccess.WRITE)
					f.store_var([a[Mesh.ARRAY_VERTEX],a[Mesh.ARRAY_TEX_UV],a[Mesh.ARRAY_INDEX],a[Mesh.ARRAY_NORMAL]]); f.close()
					var g=FileAccess.open("/tmp/kn/%s_%d.obj"%[k[0],si],FileAccess.WRITE)
					for v in a[Mesh.ARRAY_VERTEX]: g.store_line("v %f %f %f"%[v.x,v.y,v.z])
					for v in a[Mesh.ARRAY_TEX_UV]: g.store_line("t %f %f"%[v.x,v.y])
					var ix=a[Mesh.ARRAY_INDEX]
					for i in range(0,ix.size(),3): g.store_line("f %d %d %d"%[ix[i],ix[i+1],ix[i+2]])
					g.close()
					var im=(m.albedo_texture as Texture2D).get_image(); im.decompress(); im.save_png("/tmp/kn/%s_%d.png"%[k[0],si])
	quit()
