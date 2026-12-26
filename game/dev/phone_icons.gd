extends SceneTree
## godot --headless --path . --script res://dev/phone_icons.gd     Draws the icons for Android from tools/icon/icon.svg.
func _init() -> void:
	var svg := FileAccess.get_file_as_string("res://../tools/icon/icon.svg"); var night := Color("16224a")
	_put(svg, 192, 184, Color.TRANSPARENT, "main"); _put(svg, 432, 248, Color.TRANSPARENT, "front")        # the phone cuts a circle or a square out of the middle 264
	var b := Image.create_empty(432, 432, false, Image.FORMAT_RGBA8); b.fill(night); b.save_png("res://phone_icons/back.png"); quit()
func _put(svg: String, side: int, wide: int, on: Color, to: String) -> void:
	var i := Image.new(); i.load_svg_from_string(svg, 3.0); i.resize(wide, wide, Image.INTERPOLATE_LANCZOS); i.convert(Image.FORMAT_RGBA8); var o := Image.create_empty(side, side, false, Image.FORMAT_RGBA8); o.fill(on); o.blend_rect(i, Rect2i(0, 0, wide, wide), Vector2i.ONE * ((side - wide) / 2)); o.save_png("res://phone_icons/%s.png" % to)
