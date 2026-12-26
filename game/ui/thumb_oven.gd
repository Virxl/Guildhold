class_name ThumbOven extends Node
## Draws the card pictures, a few in each frame, and keeps the finished ones. Nothing here runs once they are done.

const SHARP := 4               # drawn this many times larger, and then made small
static var AT_ONCE := 1 if Phone.on else 3
const ROOM := 24 * 1024 * 1024 # bytes kept for later; a picture on the screen is held by its card anyway
static var shelf := {}
static var full := 0
static var one: ThumbOven
var line: Array[Thumb] = []
var busy := false


static func ready_made(k: String) -> Texture2D:
	if k not in shelf: return null
	var t: Texture2D = shelf[k]; shelf.erase(k); shelf[k] = t; return t        # the last one used goes to the end


static func order(t: Thumb) -> void:
	if DisplayServer.get_name() == "headless": return        # nothing is drawn there
	if not is_instance_valid(one): one = ThumbOven.new(); one.name = "ThumbOven"; one.process_mode = Node.PROCESS_MODE_ALWAYS; t.get_tree().root.add_child.call_deferred(one)
	if t not in one.line: one.line.append(t); one.set_process(true)


func _exit_tree() -> void: line.clear()
func _process(_d: float) -> void:
	if busy: return
	var now := {}; var later: Array[Thumb] = []
	for i in line.size():
		if not is_instance_valid(line[i]): continue
		var t := line[i]
		if not t.is_visible_in_tree(): continue        # it asks again when it is seen
		var k := t.wants(); var have := ready_made(k)
		if k == t.key: continue
		if have: t.take(k, have)
		elif k in now or now.size() >= AT_ONCE: later.append(t)
		else: now[k] = [t, _bake(t)]
	line = later
	if now.is_empty(): set_process(not line.is_empty()); return
	busy = true; await RenderingServer.frame_post_draw; busy = false
	for k: String in now:
		var v: SubViewport = now[k][1]; var img := v.get_texture().get_image() if is_inside_tree() else null; v.queue_free()
		if img == null or img.is_empty(): continue
		img.convert(Image.FORMAT_RGBA8); var tex := ImageTexture.create_from_image(img); _keep(k, tex)
		if is_instance_valid(now[k][0]): var t: Thumb = now[k][0]; if t.is_inside_tree() and t.wants() == k: t.take(k, tex)


static func _keep(k: String, t: Texture2D) -> void:
	shelf[k] = t; full += t.get_width() * t.get_height() * 4
	while full > ROOM and shelf.size() > 1: var old: String = shelf.keys()[0]; var o: Texture2D = shelf[old]; full -= o.get_width() * o.get_height() * 4; shelf.erase(old)


## A large picture inside a small one. Both are drawn once.
func _bake(t: Thumb) -> SubViewport:
	var z := t.pixels(); var small := _view(z); small.transparent_bg = true; var large := _view(z * SHARP); large.add_child(ThumbScene.new().make(t.kind, Vector2(z * SHARP), t.locked)); small.add_child(large)
	var m := ShaderMaterial.new(); m.shader = preload("res://shaders/thumb_down.gdshader"); m.set_shader_parameter("big", Vector2(z * SHARP)); m.set_shader_parameter("radius", t.radius * t._dense()); m.set_shader_parameter("bottom", float(t.round_bottom))
	var s := Sprite2D.new(); s.texture = large.get_texture(); s.centered = false; s.scale = Vector2.ONE / SHARP; s.material = m; s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR; small.add_child(s); add_child(small); return small


func _view(z: Vector2i) -> SubViewport:
	var v := SubViewport.new(); v.size = z; v.disable_3d = true; v.gui_disable_input = true; v.handle_input_locally = false; v.render_target_update_mode = SubViewport.UPDATE_ONCE; v.render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS; return v
