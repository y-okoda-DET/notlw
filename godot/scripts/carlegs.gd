## Mio in the passenger seat (2026-12-12, ユーザー試作321 #2「ここ自分の足が見えないの変だね」): the sitting clip is a chair's,
## the shins straight down under the knees, so from her eye the knees hid the shins and the feet. In a car the feet go out
## into the footwell: each foot is put `reach` m further forward on the same floor height, the hip stays, and the knee is
## found between them (two bones; it rises as it does in a car seat). The foot keeps the clip's own turn.
## A SkeletonModifier3D, as headrest.gd. (Opening the knee alone lifted the feet 14 cm off the floor.)
extends SkeletonModifier3D
var reach := 0.12   # (.25 put the feet further out, but the knees dropped from under her hands)
var dbg := 0

func _process_modification():
	var sk := get_skeleton()
	if sk == null: return
	for s in ["l", "r"]:
		var ti := sk.find_bone("thigh_" + s); var ci := sk.find_bone("calf_" + s); var fi := sk.find_bone("foot_" + s)
		if ti < 0 or ci < 0 or fi < 0: continue
		var tg := sk.get_bone_global_pose(ti); var cg := sk.get_bone_global_pose(ci); var fg := sk.get_bone_global_pose(fi)
		var h := tg.origin; var k := cg.origin; var f := fg.origin
		var l1 := (k - h).length(); var l2 := (f - k).length()
		var n := (k - h).cross(f - k)
		if n.length() < 1e-5 or l1 < 1e-3 or l2 < 1e-3: continue
		n = n.normalized()
		var fw := k - h; fw.y = 0.0
		if fw.length() < 1e-4: continue
		var t := f + fw.normalized() * reach
		var dv := t - h; var d := clampf(dv.length(), absf(l1 - l2) + 0.01, l1 + l2 - 0.01)
		var ca := clampf((l1 * l1 + d * d - l2 * l2) / (2.0 * l1 * d), -1.0, 1.0)
		var ang := acos(ca); var dir := dv.normalized()
		var k1 := h + (Basis(n, ang) * dir) * l1; var k2 := h + (Basis(n, -ang) * dir) * l1
		var kn := k1 if k1.y > k2.y else k2   # the knee up, as in a car seat
		t = h + dir * d
		var q1 := Quaternion((k - h).normalized(), (kn - h).normalized())
		sk.set_bone_global_pose(ti, Transform3D(Basis(q1) * tg.basis, h))
		var cg2 := sk.get_bone_global_pose(ci); var f2 := sk.get_bone_global_pose(fi).origin
		var q2 := Quaternion((f2 - cg2.origin).normalized(), (t - cg2.origin).normalized())
		sk.set_bone_global_pose(ci, Transform3D(Basis(q2) * cg2.basis, cg2.origin))
		sk.set_bone_global_pose(fi, Transform3D(fg.basis, sk.get_bone_global_pose(fi).origin))
		if dbg < 2 and Engine.get_process_frames() > 200 and "--carlegdbg" in OS.get_cmdline_user_args():
			dbg += 1; print("CARLEGS %s h=%s k0=%s k1=%s f0=%s f1=%s" % [s, str(h), str(k), str(sk.get_bone_global_pose(ci).origin), str(f), str(sk.get_bone_global_pose(fi).origin)])
