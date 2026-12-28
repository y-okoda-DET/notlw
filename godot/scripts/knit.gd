## 夏希の乾いたセーター（2026-12-28、ユーザー「一緒に入れる」）。濡れた服は wet.gd
# Her pale jersey was printed at the tone of her skin and read as bare skin in the car, the evening, the hall at eight and by night. As
# with 真琴's sweater (決定事項 2026-11-26) it is the cloth that is made darker, not the print: a bright grey knit, its ribs deeper,
# a dark band at the neck and at both cuffs. One grey picture for each of her two bodies (godot/check/knit/make.py; "car" and "lamp": the evening's, deeper, under the car's windows and the film lamp of 第1章), multiplied over
# her texture as the material's detail layer: skin, hair and jeans are white in it and stay as they were. wet.gd makes a
# material of its own from the texture alone, so the wet jersey of 3時半, 4時 and the car at 2時半 is not touched
extends RefCounted
static var pics := {}
static func put_on(d: BaseMaterial3D, body := ""):
	if "--knit0" in OS.get_cmdline_user_args() or d == null or d.albedo_texture == null: return
	if body == "": body = "dusk" if String(d.albedo_texture.resource_path).contains("/dusk/") else "night"
	if not pics.has(body):
		var path := "res://ui/natsuki_knit_%s.png" % body
		if not ResourceLoader.exists(path): return
		var im: Image = (load(path) as Texture2D).get_image()
		if im.is_compressed(): im.decompress()
		im.convert(Image.FORMAT_RGB8)   # (an L8 texture is read as it is, not as sRGB: the cloth came out three times too light)
		if not im.has_mipmaps(): im.generate_mipmaps()   # (far off, the ribs would crawl)
		pics[body] = ImageTexture.create_from_image(im)
	d.detail_enabled = true; d.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL; d.detail_uv_layer = BaseMaterial3D.DETAIL_UV_1
	d.detail_albedo = pics[body]
	if d.normal_enabled: d.detail_normal = d.normal_texture   # (the detail layer lays its own normal over hers: without one the folds went flat)
	print("KNIT ", body)
