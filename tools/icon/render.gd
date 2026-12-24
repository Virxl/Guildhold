extends SceneTree
## godot --headless --script render.gd -- <this folder> <out folder>: every size of the icon as PNG
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	for z: int in [16, 20, 24, 32, 40, 48, 64, 96, 128, 184, 256, 512, 1024]:
		var i := Image.new(); var e := i.load_svg_from_string(FileAccess.get_file_as_string(a[0] + ("/icon_tiny.svg" if z <= 20 else "/icon_small.svg" if z <= 32 else "/icon.svg")), z * 4 / 512.0 if z < 512 else z / 512.0)
		if z < 512: i.resize(z, z, Image.INTERPOLATE_LANCZOS)
		i.save_png(a[1] + "/%d.png" % z); print(z, " ", e, " ", i.get_size())
	quit()
