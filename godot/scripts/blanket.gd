extends MeshInstance3D
## 2026-12-02（ユーザー、試作310「この時点では、夏希の体には毛布がかかっているはず」）: the blanket over Natsuki, as ch5.gd
## lays it (the same height field and plaid), for the prologue at five, which is not a ch5 (ch0 extends fps.gd). Add it to
## the tree, then setup() once she lies where she will stay; it moves only its loose hem in the draught.
const BL_W := 1.1        # across her (m): the hall is narrow (wider, it ran into the wall and over the step)
const BL_L := 1.0        # from her shoulders toward her feet (m)
const BL_NU := 36
const BL_NV := 32
var bl_frame := Transform3D()      # the blanket's own frame: x across her, z from her shoulders down, y up; origin its top middle
var bl_h := PackedFloat32Array()   # the cloth's height above the boards, per grid point
var bl_free := PackedFloat32Array() # 0 where it rests on her or on the boards' middle, 1 at the loose hem
var bl_body := PackedFloat32Array() # her height under it (−1: nothing)
var bl_t := 0.0
var bl_lim_p := PackedFloat32Array()   # per row: how far across (+x) before a wall
var bl_lim_n := PackedFloat32Array()

func setup(nat: Node3D, nsk: Skeleton3D, c: Vector3, h: Vector3, exclude: Array):
	var along := Vector3(c.x - h.x, 0.0, c.z - h.z).normalized()   # head to feet
	var across := along.cross(Vector3.UP).normalized()
	var top := c - along * 0.08                                      # the top edge just over her shoulders: her face stays bare
	var fy := 0.003   # the hall's boards (her pool of blood lies at this height too)
	bl_frame = Transform3D(Basis(across, Vector3.UP, along), Vector3(top.x, fy, top.z))
	var inv := bl_frame.affine_inverse()
	var nu := BL_NU + 1; var nv := BL_NV + 1
	bl_body = PackedFloat32Array(); bl_body.resize(nu * nv); bl_body.fill(-1.0)
	var sk_t := nsk.global_transform
	var n_v := 0
	for mi in nat.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null or m.skin == null or not m.visible: continue
		var nm := String(m.name)
		if nm.contains("phone") or nm.contains("_scr"): continue
		var binds := []
		for j in m.skin.get_bind_count():
			var bn := m.skin.get_bind_name(j)
			var bi := nsk.find_bone(bn) if bn != "" else m.skin.get_bind_bone(j)
			binds.append(sk_t * nsk.get_bone_global_pose(bi) * m.skin.get_bind_pose(j))
		for si in m.mesh.get_surface_count():
			var arr: Array = m.mesh.surface_get_arrays(si)
			var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var bs = arr[Mesh.ARRAY_BONES]; var ws = arr[Mesh.ARRAY_WEIGHTS]
			if bs == null or ws == null or (bs as Array).is_empty(): continue
			var per: int = (bs as Array).size() / vs.size()
			for vi in range(0, vs.size(), 2):   # every other vertex is plenty for a 3 cm grid
				var p := Vector3.ZERO
				for q in per:
					var w: float = ws[vi * per + q]
					if w <= 0.0: continue
					p += (binds[bs[vi * per + q]] as Transform3D) * vs[vi] * w
				var l := inv * p
				var iu := int(round((l.x / BL_W + 0.5) * BL_NU)); var iv := int(round(l.z / BL_L * BL_NV))
				if iu < 0 or iv < 0 or iu >= nu or iv >= nv: continue
				var k := iv * nu + iu
				if l.y > bl_body[k]: bl_body[k] = l.y
				n_v += 1
	# the cloth: under a sheet laid over her, each point is as high as the highest of her nearby less a cloth's fall
	# (steep near her, flattening as it reaches the boards), smoothed, and never into her or into the floor
	var du := BL_W / BL_NU; var dv := BL_L / BL_NV
	bl_h = PackedFloat32Array(); bl_h.resize(nu * nv); bl_free = PackedFloat32Array(); bl_free.resize(nu * nv)
	var R := 9
	for iv in nv:
		for iu in nu:
			var best := 0.004
			for jv in range(maxi(0, iv - R), mini(nv, iv + R + 1)):
				for ju in range(maxi(0, iu - R), mini(nu, iu + R + 1)):
					var hb: float = bl_body[jv * nu + ju]
					if hb <= 0.0: continue
					var d := Vector2((ju - iu) * du, (jv - iv) * dv).length()
					var drop := 1.9 * d + 2.2 * d * d   # the hang: steep off her, out to the boards
					best = maxf(best, hb + 0.025 - drop)
			bl_h[iv * nu + iu] = best
	for it in 3:   # soften the tent's ridges into a cloth's roundness
		var sm := bl_h.duplicate()
		for iv in range(1, nv - 1):
			for iu in range(1, nu - 1):
				var k := iv * nu + iu
				sm[k] = 0.4 * bl_h[k] + 0.15 * (bl_h[k - 1] + bl_h[k + 1] + bl_h[k - nu] + bl_h[k + nu])
		bl_h = sm
	var rng := RandomNumberGenerator.new(); rng.seed = 1704
	var ph := [rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU]
	for iv in nv:
		for iu in nu:
			var k := iv * nu + iu
			var x := (float(iu) / BL_NU - 0.5) * BL_W; var z := float(iv) / BL_NV * BL_L
			var hb: float = bl_body[k]
			var on_her := hb > 0.0 and bl_h[k] < hb + 0.06
			var hang := clampf((bl_h[k] - 0.01) / 0.12, 0.0, 1.0) * (0.0 if on_her else 1.0)
			var flat := 1.0 - clampf(bl_h[k] / 0.02, 0.0, 1.0)
			# folds that run down off her (along the slope: across her, they run from her toward the boards)
			var fold := sin(z * 23.0 + ph[0] + 2.0 * sin(x * 3.0)) * 0.6 + sin(z * 41.0 + ph[1]) * 0.25
			var ridge := sin(x * 17.0 + z * 9.0 + ph[2]) * sin(z * 13.0 - x * 5.0)   # soft heaps where it lies on the boards
			var e := 0.022 * hang * fold + 0.012 * flat * maxf(ridge, 0.0)
			# the hem: the last few centimetres turn up a little; the top edge folded back once over her shoulders
			var edge := minf(minf(iu, BL_NU - iu), minf(iv, BL_NV - iv))
			if edge <= 1: e += 0.006
			if iv <= 2: e += 0.012 * (1.0 - iv / 2.0)
			bl_h[k] = maxf(bl_h[k] + e, (hb + 0.012) if hb > 0.0 else 0.003)
			bl_free[k] = clampf(1.0 - edge / 6.0, 0.0, 1.0) * (1.0 if not on_her else 0.15)
	# 2026-11-17 夜（ユーザー「毛布が壁を通り抜けてしまっている」）: where she lies by a wall (the cellar stair's side, the
	# hall's boarding) the sheet stops at the wall and goes up it a little, not through it. Per row, how far it can go each side
	bl_lim_p = PackedFloat32Array(); bl_lim_n = PackedFloat32Array(); bl_lim_p.resize(nv); bl_lim_n.resize(nv)
	var ss := get_viewport().world_3d.direct_space_state
	for iv in nv:
		var zc := float(iv) / BL_NV * BL_L
		for sd in [1.0, -1.0]:
			var lim := BL_W * 0.5
			for hh in [0.06, 0.25]:
				var a0: Vector3 = bl_frame * Vector3(0.0, hh, zc)
				var a1: Vector3 = bl_frame * Vector3(sd * BL_W * 0.5, hh, zc)
				var q := PhysicsRayQueryParameters3D.create(a0, a1)
				q.exclude = exclude
				var hit := ss.intersect_ray(q)
				if not hit.is_empty(): lim = minf(lim, maxf(0.05, a0.distance_to(hit.position) - 0.025))
			if sd > 0.0: bl_lim_p[iv] = lim
			else: bl_lim_n[iv] = lim
	print("BLANKET body verts %d floor %.3f" % [n_v, fy])

func _blanket_mesh() -> ArrayMesh:
	var nu := BL_NU + 1; var nv := BL_NV + 1
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# the draught comes up the hall from the kitchen end: the loose hem on that side lifts and settles
	var gust := 0.5 + 0.5 * sin(bl_t * 1.3) * sin(bl_t * 0.47 + 1.0)
	var ys := PackedFloat32Array(); ys.resize(nu * nv)
	for iv in nv:
		for iu in nu:
			var k := iv * nu + iu
			var x := (float(iu) / BL_NU - 0.5) * BL_W; var z := float(iv) / BL_NV * BL_L
			ys[k] = bl_h[k] + bl_free[k] * gust * (0.012 + 0.006 * sin(bl_t * 4.1 + x * 6.0 + z * 4.0))
	var du := BL_W / BL_NU; var dv := BL_L / BL_NV
	for iv in nv:
		for iu in nu:
			var k := iv * nu + iu
			var x := (float(iu) / BL_NU - 0.5) * BL_W; var z := float(iv) / BL_NV * BL_L
			var y: float = ys[k]
			if bl_lim_p.size() == nv:   # against a wall: it stops there and goes up it by what was left over
				var lim: float = bl_lim_p[iv] if x > 0.0 else bl_lim_n[iv]
				if absf(x) > lim: y = maxf(y, 0.003) + minf(absf(x) - lim, 0.12); x = signf(x) * lim
			# the normal from the heights around (SurfaceTool.generate_normals left it unlit: black)
			var dx: float = (ys[iv * nu + mini(iu + 1, BL_NU)] - ys[iv * nu + maxi(iu - 1, 0)]) / (du * float(mini(iu + 1, BL_NU) - maxi(iu - 1, 0)))
			var dz: float = (ys[mini(iv + 1, BL_NV) * nu + iu] - ys[maxi(iv - 1, 0) * nu + iu]) / (dv * float(mini(iv + 1, BL_NV) - maxi(iv - 1, 0)))
			st.set_normal(Vector3(-dx, 1.0, -dz).normalized())
			st.set_uv(Vector2(float(iu) / BL_NU * 3.7, float(iv) / BL_NV * 3.3))   # a check about 15 cm
			st.add_vertex(Vector3(x, y, z))
	for iv in BL_NV:
		for iu in BL_NU:
			var a := iv * nu + iu
			st.add_index(a); st.add_index(a + nu); st.add_index(a + 1)   # wound so its normals face up (the other way it was lit from below: black)
			st.add_index(a + 1); st.add_index(a + nu); st.add_index(a + nu + 1)
	return st.commit()

func _plaid() -> Image:
	var n := 256
	var img := Image.create(n, n, false, Image.FORMAT_RGB8)
	var base := Color(0.50, 0.30, 0.17)    # a faded rust
	var band := Color(0.20, 0.17, 0.14)    # dark brown bands
	var thin := Color(0.72, 0.62, 0.42)    # a pale thin line
	var rng := RandomNumberGenerator.new(); rng.seed = 77
	for y in n:
		for x in n:
			var bx := (x % 128) < 34; var by := (y % 128) < 34
			var tx := absi(x % 128 - 80) < 3; var ty := absi(y % 128 - 80) < 3
			var c := base
			if bx and by: c = band.darkened(0.25)
			elif bx or by: c = base.lerp(band, 0.7)   # a woven check: half where one band crosses the ground
			if tx or ty: c = c.lerp(thin, 0.6)
			c = c.darkened(rng.randf_range(0.0, 0.12) + (0.06 if (x + y) % 4 < 2 else 0.0))   # the twill and the wool
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	return img

func _ready():
	var dm := StandardMaterial3D.new()
	dm.albedo_texture = ImageTexture.create_from_image(_plaid())
	dm.roughness = 1.0; dm.cull_mode = BaseMaterial3D.CULL_DISABLED
	dm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	material_override = dm
	gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC   # the dawn reaches it through the house's light (disabled, it was a black sheet)

func show_now():
	mesh = _blanket_mesh(); global_transform = bl_frame

func _process(dt):
	if mesh == null: return
	bl_t += dt
	if Engine.get_process_frames() % 2 == 0: mesh = _blanket_mesh()
