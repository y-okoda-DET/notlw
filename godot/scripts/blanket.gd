extends MeshInstance3D
## 2026-12-02（ユーザー、試作310「この時点では、夏希の体には毛布がかかっているはず」）: the blanket over Natsuki, as ch5.gd
## lays it (the same height field and plaid), for the prologue at five, which is not a ch5 (ch0 extends fps.gd). Add it to
## the tree, then setup() once she lies where she will stay; it moves only its loose hem in the draught.
## 2026-12-20（ユーザー、試作333「夏希にかかっているブランケットのかたちが変」「毛布がはみ出てきている」）: it was a height
## field on a fixed 1.1 × 1.0 m grid: over the body as the fall had left it (hips in the air) it stood up as a tent of flat
## sheets; at a wall its spare width was stood up the wall as a fin; and where the stair's side has no wall to stop a ray it
## ran on over the cellar stair. Now, one sheet for 第5章・第6章 and the prologue (ch5.gd lays this same node):
##  - a real blanket's size, from her shoulders to past her feet;
##  - each row across is a fixed length of cloth laid over her from the middle outward, so over her it draws its edges in
##    and the hem lies on the boards where the cloth runs out (not a rectangle stamped on the floor);
##  - it lies only on the hall's own boards: a row stops short of a wall, of the stair, of the open cellar stair, and what is
##    left of it lies folded back on itself there, flat.
const BL_W := 1.05       # the cloth, across her (m)
const BL_L := 1.60       # and from her shoulders toward her feet, at most
const BL_NU := 44
const BL_NV := 50
var bl_len := BL_L
var bl_frame := Transform3D()      # the blanket's own frame: x across her, z from her shoulders down, y up; origin its top middle
var bl_p := PackedVector3Array()   # the sheet as it lies, per grid point
var bl_free := PackedFloat32Array() # 0 where it rests on her or on the boards' middle, 1 at the loose hem
var bl_body := PackedFloat32Array() # her height under it (−1: nothing)
var bl_t := 0.0
# 2026-12-23（ユーザー「毛布をかけるアニメーションが変」）: turning it back was the whole sheet squashed to 58 % of its length. Now the
# cloth folds: the part above the fold line goes over on itself, on a roll of its own thickness, and its free edge follows
# the hands (edge_at). fold: how far down the sheet the fold is (a part of its length; 0: it lies as it was laid)
var fold := 0.0
var edge_lift := 0.0     # m: the free edge held up off what is under it
var moving := false
const FOLD_R := 0.022
func _row(ps: PackedVector3Array, v: float, iu: int) -> Vector3:
	var nu := BL_NU + 1
	var f := clampf(v, 0.0, 1.0) * BL_NV; var i := mini(int(f), BL_NV - 1)
	return ps[i * nu + iu].lerp(ps[(i + 1) * nu + iu], f - i)
func _folded(ps: PackedVector3Array) -> PackedVector3Array:
	if fold < 0.004: 
		if edge_lift > 0.0:
			var o2 := ps.duplicate()
			for iv in 10:
				for iu in BL_NU + 1: o2[iv * (BL_NU + 1) + iu].y += edge_lift * pow(1.0 - iv / 10.0, 1.6)
			return o2
		return ps
	var out := ps.duplicate(); var nu := BL_NU + 1
	var arc := PI * FOLD_R
	for iv in BL_NV + 1:
		var v := float(iv) / BL_NV
		if v >= fold: break
		var d := (fold - v) * bl_len
		var free := clampf(1.0 - v / maxf(fold, 0.001), 0.0, 1.0)
		for iu in nu:
			if d < arc:
				var th := d / FOLD_R; var base := _row(ps, fold, iu)
				out[iv * nu + iu] = base + Vector3(0, FOLD_R * (1.0 - cos(th)), -FOLD_R * sin(th))
			else:
				var b := _row(ps, fold + (d - arc) / bl_len, iu)
				# the upper layer lies loosely: a soft wave, and the free edge up where the hands have it
				var wave := 0.006 * sin(iu * 0.55 + d * 14.0) + 0.004 * sin(iu * 0.21 - d * 23.0)
				out[iv * nu + iu] = b + Vector3(0, 0.010 + 2.0 * FOLD_R * exp(-(d - arc) / 0.07) + wave + edge_lift * pow(free, 3.0), 0)
	return out
# the middle of the free edge, a part u across (-1..1), in the world
func edge_at(u: float) -> Vector3:
	var ps := _folded(bl_p)
	return bl_frame * ps[clampi(BL_NU / 2 + int(round(u * BL_NU / 2)), 0, BL_NU)]

const GN := 48           # the ground it is laid on: a grid across (finer than the cloth's), per row
const GW := 1.56         # how far across the ground is looked at (m)

func _ray(ss: PhysicsDirectSpaceState3D, a: Vector3, b: Vector3, exclude: Array) -> Dictionary:
	var ex := exclude.duplicate()
	for it in 5:
		var q := PhysicsRayQueryParameters3D.create(a, b); q.exclude = ex
		var hit := ss.intersect_ray(q)
		if hit.is_empty(): return hit
		var col = hit.get("collider")
		# people are not walls (Makoto kneels by her to lay it), nor is her own body
		if col is CharacterBody3D or (col is Node and String((col as Node).name).to_lower().contains("natsuki")): ex.append(hit.rid); continue
		return hit
	return {}

func setup(nat: Node3D, nsk: Skeleton3D, c: Vector3, h: Vector3, exclude: Array):
	if nsk.has_method("force_update_all_bone_transforms"): nsk.force_update_all_bone_transforms()
	var fy := 0.003   # the hall's boards (her pool of blood lies at this height too)
	# her line: from her chest to her hips (she lies curled a little: the head is off that line)
	var pb := nsk.find_bone("pelvis"); var sb := nsk.find_bone("spine_03")
	var along := Vector3(c.x - h.x, 0.0, c.z - h.z).normalized()   # head to feet
	if pb >= 0 and sb >= 0:
		var pw: Vector3 = nsk.global_transform * nsk.get_bone_global_pose(pb).origin
		var sw: Vector3 = nsk.global_transform * nsk.get_bone_global_pose(sb).origin
		var al := Vector3(pw.x - sw.x, 0.0, pw.z - sw.z)
		if al.length() > 0.05: along = al.normalized()
	var across := along.cross(Vector3.UP).normalized()
	# her skinned points, as she lies
	var pts := PackedVector3Array()
	var sk_t := nsk.global_transform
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
				pts.append(p)
	# the top edge just over her shoulders (her face stays bare); the middle of the sheet over the middle of her, not over
	# her spine (her knees and arms are before her); its foot past her feet
	var top := c - along * 0.18   # (2026-12-21, the user's photographs: up to her neck)
	var x0 := 1e9; var x1 := -1e9; var z1 := 0.0
	for p in pts:
		var d := p - top
		var z := d.dot(along)
		if z < 0.0: continue
		var x := d.dot(across)
		x0 = minf(x0, x); x1 = maxf(x1, x); z1 = maxf(z1, z)
	if x0 > x1: x0 = 0.0; x1 = 0.0
	top += across * ((x0 + x1) * 0.5)
	# 2026-12-21（ユーザーの写真 docs/参考写真/うつ伏せに倒れた人_毛布あり_なし_6枚）: from her shoulders to the middle of her calves; her feet out
	bl_len = clampf(z1 * 0.78, 0.9, BL_L)
	bl_frame = Transform3D(Basis(across, Vector3.UP, along), Vector3(top.x, fy, top.z))
	var inv := bl_frame.affine_inverse()
	var nu := BL_NU + 1; var nv := BL_NV + 1
	var gn := GN + 1; var gdx := GW / GN; var dv := bl_len / BL_NV
	bl_body = PackedFloat32Array(); bl_body.resize(gn * nv); bl_body.fill(-1.0)
	for p in pts:
		var l := inv * p
		var iu := int(round((l.x / GW + 0.5) * GN)); var iv := int(round(l.z / bl_len * BL_NV))
		if iu < 0 or iv < 0 or iu >= gn or iv >= nv: continue
		var k := iv * gn + iu
		if l.y > bl_body[k]: bl_body[k] = l.y
	# what a sheet makes of her: at each point as high as the highest of her nearby less a cloth's fall (it spans her
	# hollows and comes off her sides in a slope), smoothed, never into her or the boards
	var th := PackedFloat32Array(); th.resize(gn * nv)
	var R := 10
	for iv in nv:
		for iu in gn:
			var best := 0.004
			for jv in range(maxi(0, iv - R), mini(nv, iv + R + 1)):
				for ju in range(maxi(0, iu - R), mini(gn, iu + R + 1)):
					var hb: float = bl_body[jv * gn + ju]
					if hb <= 0.0: continue
					var d := Vector2((ju - iu) * gdx, (jv - iv) * dv).length()
					best = maxf(best, hb + 0.02 - (1.1 * d + 3.2 * d * d))
			th[iv * gn + iu] = best
	for it in 4:
		var sm := th.duplicate()
		for iv in range(1, nv - 1):
			for iu in range(1, gn - 1):
				var k := iv * gn + iu
				sm[k] = maxf(0.4 * th[k] + 0.15 * (th[k - 1] + th[k + 1] + th[k - gn] + th[k + gn]), bl_body[k] + 0.012)
		th = sm
	# the boards it may lie on, per row: out from the middle until a wall, a step, or no floor (the open cellar stair,
	# the stair's own side: nothing there stops a ray along the floor, but there are no boards under it)
	var ss := get_viewport().world_3d.direct_space_state
	var lim_p := PackedFloat32Array(); var lim_n := PackedFloat32Array(); lim_p.resize(nv); lim_n.resize(nv)
	# laid in a scene's first frame (the prologue), the house's colliders are not in the physics space yet: no ray finds the
	# boards. Then it is laid without the walls for now, and laid again two physics frames on (_again)
	var gc: Vector3 = bl_frame * Vector3(0.0, 0.45, bl_len * 0.5)
	var hc := _ray(ss, gc, gc + Vector3.DOWN * 0.75, exclude)
	var known: bool = not hc.is_empty() and absf((hc.position as Vector3).y - fy) < 0.05   # (bodies just added sit at the world's origin until the space is stepped)
	if not known and not tried: tried = true; _again(nat, nsk, c, h, exclude)
	for iv in nv:
		var zc := float(iv) / BL_NV * bl_len
		for sdv in [1.0, -1.0]:
			var sd: float = sdv
			var lim := GW * 0.5
			for hh in ([0.06, 0.25] if known else []):
				var a0: Vector3 = bl_frame * Vector3(0.0, hh, zc)
				var a1: Vector3 = bl_frame * Vector3(sd * GW * 0.5, hh, zc)
				var hit := _ray(ss, a0, a1, exclude)
				if not hit.is_empty(): lim = minf(lim, a0.distance_to(hit.position))
			var x := 0.06
			while known and x < lim:
				var g: Vector3 = bl_frame * Vector3(sd * x, 0.45, zc)
				var hit2 := _ray(ss, g, g + Vector3.DOWN * 0.75, exclude)
				if hit2.is_empty() or absf((hit2.position as Vector3).y - fy) > 0.05: lim = x; break
				x += 0.04
			lim = maxf(0.05, lim - 0.04)
			if sd > 0.0: lim_p[iv] = lim
			else: lim_n[iv] = lim
	for arr2 in [lim_p, lim_n]:   # a wall's edge is not a notch in the hem: each row no further than its neighbours allow
		var src: PackedFloat32Array = (arr2 as PackedFloat32Array).duplicate()
		for iv in nv:
			var m := 1e9
			for jv in range(maxi(0, iv - 2), mini(nv, iv + 3)): m = minf(m, src[jv] + absf(jv - iv) * 0.03)
			arr2[iv] = m
	# the sheet: each row a fixed length of cloth, from her middle outward over that profile
	var rng := RandomNumberGenerator.new(); rng.seed = 1704
	var ph := [rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU]
	bl_p = PackedVector3Array(); bl_p.resize(nu * nv); bl_free = PackedFloat32Array(); bl_free.resize(nu * nv)
	var hu := BL_NU / 2
	for iv in nv:
		var z := float(iv) / BL_NV * bl_len
		# the cloth is not cut square to her: its sides wander a few centimetres, and it lies a little askew
		var half := BL_W * 0.5 + 0.03 * sin(z * 2.3 + ph[0]) + 0.015 * sin(z * 7.0 + ph[1])
		var off := 0.05 * (z / bl_len - 0.5)
		for sdv in [1.0, -1.0]:
			var sd: float = sdv
			var lim: float = lim_p[iv] if sd > 0.0 else lim_n[iv]
			var side_half := half + sd * off
			# walk out along the profile, 1 cm at a time: where is each cloth point
			var xs := PackedFloat32Array(); var ys := PackedFloat32Array(); var arcs := PackedFloat32Array()
			var x := 0.0; var arc := 0.0
			var y := _th(th, gn, iv, 0.0)
			xs.append(x); ys.append(y); arcs.append(arc)
			while arc < side_half and x < lim:
				var xn := minf(x + 0.01, lim)
				var yn := _th(th, gn, iv, sd * xn)
				arc += Vector2(xn - x, yn - y).length(); x = xn; y = yn
				xs.append(x); ys.append(y); arcs.append(arc)
			var spare := maxf(side_half - arc, 0.0)   # cloth left over at a wall
			var j := 0
			for i in range(0, hu + 1):
				var a := side_half * float(i) / hu
				var px: float; var py: float
				if a <= arc - (minf(0.12, arc) if spare > 0.005 else 0.0):
					while j < arcs.size() - 2 and arcs[j + 1] < a: j += 1
					var f := clampf((a - arcs[j]) / maxf(arcs[j + 1] - arcs[j], 1e-5), 0.0, 1.0) if arcs.size() > 1 else 0.0
					px = lerpf(xs[j], xs[mini(j + 1, xs.size() - 1)], f); py = lerpf(ys[j], ys[mini(j + 1, ys.size() - 1)], f)
				else:
					# at a wall: what is left of the row is gathered into the last hand's width before it, in small pleats
					var g0 := minf(0.12, arc)
					var t := clampf((a - (arc - g0)) / maxf(spare + g0, 0.01), 0.0, 1.0)
					var j0 := 0
					while j0 < arcs.size() - 2 and arcs[j0 + 1] < arc - g0: j0 += 1
					px = lerpf(xs[j0], x, t)
					py = _th(th, gn, iv, sd * px) + minf(0.02, 0.25 * spare) * absf(sin(t * PI * ceilf(maxf(spare, 0.01) / 0.07)))
				var iu := hu + int(sd) * i
				if sd < 0.0 and i == 0: continue
				var k := iv * nu + iu
				# folds: small ones running down off her where it hangs, soft heaps where it lies on the boards
				var hang := clampf((py - 0.012) / 0.10, 0.0, 1.0)
				var flat := 1.0 - clampf(py / 0.02, 0.0, 1.0)
				var wx := sd * px
				var fold := sin(z * 21.0 + ph[2] + 2.0 * sin(wx * 3.0)) * 0.6 + sin(z * 37.0 + ph[3]) * 0.3
				var ridge := sin(wx * 15.0 + z * 8.0 + ph[2]) * sin(z * 11.0 - wx * 5.0)
				var e := 0.010 * hang * fold * clampf(absf(wx) / 0.2, 0.0, 1.0) + 0.012 * flat * maxf(ridge, 0.0)
				var edge := minf(float(hu - i), minf(iv, BL_NV - iv))
				if edge <= 1.0: e += 0.005
				bl_p[k] = Vector3(wx, maxf(py + e, 0.004), z)
				bl_free[k] = clampf(1.0 - edge / 5.0, 0.0, 1.0) * (0.2 if py > 0.05 else 1.0)
	# its foot, past her feet, and its top: let down to the boards over the last rows rather than cut off in the air
	for iv in range(BL_NV - 3, nv):
		var kf := float(iv - (BL_NV - 3)) / 3.0
		for iu in nu:
			var k := iv * nu + iu
			bl_p[k].y = lerpf(bl_p[k].y, minf(bl_p[k].y, 0.012), kf * kf)
	print("BLANKET body verts %d floor %.3f len %.2f mid %.2f" % [pts.size(), fy, bl_len, (x0 + x1) * 0.5])

var tried := false
func _again(nat: Node3D, nsk: Skeleton3D, c: Vector3, h: Vector3, exclude: Array):
	for i in 3: await get_tree().physics_frame
	if not is_instance_valid(nsk) or not is_instance_valid(nat): return
	setup(nat, nsk, c, h, exclude)
	if mesh != null: show_now()

func _th(th: PackedFloat32Array, gn: int, iv: int, x: float) -> float:
	var f := clampf((x / GW + 0.5) * GN, 0.0, float(GN))
	var i0 := int(floor(f)); var i1 := mini(i0 + 1, GN)
	return lerpf(th[iv * gn + i0], th[iv * gn + i1], f - i0)

func _blanket_mesh() -> ArrayMesh:
	var nu := BL_NU + 1; var nv := BL_NV + 1
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# the draught comes up the hall from the kitchen end: the loose hem lifts and settles, a few millimetres
	var gust := 0.5 + 0.5 * sin(bl_t * 1.3) * sin(bl_t * 0.47 + 1.0)
	var ps := bl_p.duplicate()
	for k in ps.size():
		if bl_free[k] > 0.0: ps[k].y += bl_free[k] * gust * (0.008 + 0.004 * sin(bl_t * 4.1 + ps[k].x * 6.0 + ps[k].z * 4.0))
	ps = _folded(ps)
	for iv in nv:
		for iu in nu:
			var k := iv * nu + iu
			# the normal from the points around (SurfaceTool.generate_normals left it unlit: black)
			var du: Vector3 = ps[iv * nu + mini(iu + 1, BL_NU)] - ps[iv * nu + maxi(iu - 1, 0)]
			var dv: Vector3 = ps[mini(iv + 1, BL_NV) * nu + iu] - ps[maxi(iv - 1, 0) * nu + iu]
			var n := dv.cross(du)
			if n.y < 0.0: n = -n
			st.set_normal(n.normalized() if n.length() > 1e-7 else Vector3.UP)
			st.set_uv(Vector2(float(iu) / BL_NU * BL_W / 0.30, float(iv) / BL_NV * bl_len / 0.30))   # a check about 15 cm, on the cloth (it draws in over her with the cloth)
			st.add_vertex(ps[k])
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
	dm.backlight_enabled = true; dm.backlight = Color(0.30, 0.26, 0.24)   # 2026-12-23: turned back, its near side was a black mass: the light comes a little through the cloth
	material_override = dm
	gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC   # the dawn reaches it through the house's light (disabled, it was a black sheet)

func show_now():
	mesh = _blanket_mesh(); global_transform = bl_frame

func _process(dt):
	if mesh == null: return
	bl_t += dt
	if moving or Engine.get_process_frames() % 3 == 0: mesh = _blanket_mesh()
