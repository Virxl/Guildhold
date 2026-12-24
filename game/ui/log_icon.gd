class_name LogIcon extends Control
## A picture in the collection log. Everything is drawn once, four times as large, and made small, so its edges are soft. What is missing is the same picture as one dark shape.
## what: "s0" to "s19" and "h_yard" and so on as in Thumb, "boss:3", "gear:" and the id of an item or a material, "find:key", "level", "wins".

const SHARP := 4
const SHADE := Color("33426d")
static var shelf := {}
static var _plain: CanvasItemMaterial
static var _shape: ShaderMaterial
var what := ""; var dark := false; var pic: Texture2D; var key := ""


func _init(k: String, z: Vector2, missing := false) -> void: what = k; size = z; custom_minimum_size = z; mouse_filter = MOUSE_FILTER_IGNORE; put(missing)
func put(missing: bool) -> void:
	dark = missing
	if _plain == null:
		_plain = CanvasItemMaterial.new(); _plain.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA; _shape = ShaderMaterial.new(); _shape.shader = Shader.new(); _shape.shader.code = "shader_type canvas_item; render_mode blend_premul_alpha; uniform vec4 c : source_color; void fragment() { float a = smoothstep(0.25, 0.75, texture(TEXTURE, UV).a) * c.a; COLOR = vec4(c.rgb * a, a); }"; _shape.set_shader_parameter("c", SHADE)
	material = _shape if dark else _plain; queue_redraw()
func _notification(n: int) -> void: if n in [NOTIFICATION_READY, NOTIFICATION_RESIZED, NOTIFICATION_VISIBILITY_CHANGED]: _ask()
func pixels() -> Vector2i: return Vector2i((size * maxf(0.5, get_viewport().get_final_transform().get_scale().x)).ceil()).clampi(8, 400)
func _ask() -> void:
	if not is_inside_tree() or not is_visible_in_tree(): return
	var z := pixels(); var k := "%s %d %d" % [what, z.x, z.y]; if k == key and pic: return
	key = k; if shelf.has(k): take(shelf[k])
	else: Oven.order(self)
func take(t: Texture2D) -> void: pic = t; queue_redraw()
func _draw() -> void: if pic: draw_texture_rect(pic, Rect2(Vector2.ZERO, size), false)


## Draws what is asked for, up to ten pictures in one go.
class Oven extends Node:
	static var one: Oven
	var line: Array[LogIcon] = []; var busy := false
	static func order(i: LogIcon) -> void:
		if DisplayServer.get_name() == "headless": return
		if not is_instance_valid(one): one = Oven.new(); one.name = "LogOven"; i.get_tree().root.add_child.call_deferred(one)
		if i not in one.line: one.line.append(i); one.set_process(true)
	func _process(_d: float) -> void:
		if busy: return
		var now := {}; var later: Array[LogIcon] = []; var z := Vector2i.ZERO
		for q: Variant in line:
			if not is_instance_valid(q) or not (q as LogIcon).is_inside_tree(): continue
			var i: LogIcon = q; if LogIcon.shelf.has(i.key): i.take(LogIcon.shelf[i.key]); continue
			if z == Vector2i.ZERO: z = i.pixels()
			if now.has(i.key): now[i.key].append(i)
			elif now.size() < 10 and i.pixels() == z: now[i.key] = [i]
			else: later.append(i)
		line = later; if now.is_empty(): set_process(not line.is_empty()); return
		var v := SubViewport.new(); v.disable_3d = true; v.transparent_bg = true; v.gui_disable_input = true; v.render_target_update_mode = SubViewport.UPDATE_ONCE; v.size = z * SHARP * Vector2i(mini(5, now.size()), ceili(now.size() / 5.0)); var at := 0; var cell := func(n: int) -> Vector2i: return Vector2i(n % 5, n / 5) * z * SHARP
		for k: String in now: var room := Control.new(); room.clip_contents = true; room.size = Vector2(z * SHARP); room.position = Vector2(cell.call(at)); room.add_child(LogArt.stand(now[k][0].what, Vector2(z * SHARP))); v.add_child(room); at += 1
		add_child(v); busy = true; await RenderingServer.frame_post_draw; busy = false; var img := v.get_texture().get_image(); v.queue_free(); if img == null or img.is_empty(): return
		img.convert(Image.FORMAT_RGBA8); at = 0; if LogIcon.shelf.size() > 500: LogIcon.shelf.clear()
		for k: String in now:
			var part := img.get_region(Rect2i(cell.call(at), z * SHARP)); part.shrink_x2(); part.shrink_x2(); at += 1; var t := ImageTexture.create_from_image(part); LogIcon.shelf[k] = t
			for q: Variant in now[k]: if is_instance_valid(q) and (q as LogIcon).key == k: (q as LogIcon).take(t)
