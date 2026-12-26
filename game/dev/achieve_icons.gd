extends Node
## The pictures of the achievements for Steam, 256 x 256, one in color and one in grey, drawn with the signs of the game: achieve_icons.tscn -- --offscreen out=<folder>
const Z := 256
var out := "user://achievements"


func _ready() -> void:
	get_window().size = Vector2i(320, 180); get_window().position = Vector2i(20000, 0); for a in OS.get_cmdline_user_args(): if a.begins_with("out="): out = a.trim_prefix("out=")
	DirAccess.make_dir_recursive_absolute(out); var all := Achieve.all; var v := SubViewport.new(); v.size = Vector2i(Z * 2, Z * 2); v.size_2d_override = Vector2i(Z, Z); v.size_2d_override_stretch = true; v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(v)
	var sheet := Image.create_empty(Z * 7, Z * 5 * 2, false, Image.FORMAT_RGB8)
	for i in all.size(): for got in [true, false]:
		var p := Icon.new(); p.a = all[i]; p.got = got; p.size = Vector2(Z, Z); v.add_child(p); for k in 3: await get_tree().process_frame
		await RenderingServer.frame_post_draw; var im := v.get_texture().get_image(); im.resize(Z, Z, Image.INTERPOLATE_LANCZOS); im.convert(Image.FORMAT_RGB8); im.save_png("%s/%s%s.png" % [out, all[i].id, "" if got else "_locked"]); sheet.blit_rect(im, Rect2i(0, 0, Z, Z), Vector2i(i % 7 * Z, (i / 7 + (0 if got else 5)) * Z)); p.free()
	sheet.resize(Z * 7 / 2, Z * 5, Image.INTERPOLATE_LANCZOS); sheet.save_png("user://achievements_sheet.png"); print("DONE ", all.size() * 2); get_tree().quit()


class Icon extends Control:
	var a := {}; var got := true
	func _draw() -> void:
		var m := Vector2(128, 128); var gold := PageBits.GOLD if got else Color("7d8494"); var dim := Pal.GOLD_D if got else Color("4a505e"); draw_rect(Rect2(Vector2.ZERO, size), Color("16224a") if got else Color("22252d"))
		if got: draw_texture_rect(Pal.glow_tex(), Rect2(-40, -60, 336, 300), false, Color(0.45, 0.58, 1.0, 0.45))
		draw_rect(Rect2(6, 6, 244, 244), dim, false, 4.0); draw_rect(Rect2(13, 13, 230, 230), Color(gold, 0.35), false, 1.5)
		var words: bool = str(a.short) != ""; var at := m + Vector2(0, -24.0 if words else 0.0)
		if str(a.sign).begins_with("e:"): Kit.emblem(self, str(a.sign).trim_prefix("e:"), at, 4.3 if words else 5.4, gold)
		else: PageBits.glyph(self, a.sign, at, 4.3 if words else 5.4, gold)
		draw_set_transform(Vector2.ZERO)
		if words: draw_string(Kit.sans(true), Vector2(0, 228), a.short, HORIZONTAL_ALIGNMENT_CENTER, 256, 52, Pal.CREAM if got else Color("a3a8b4"))
