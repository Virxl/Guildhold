class_name Pal
## Every colour and shared look in the game. One warm accent, used only for fire and for the thing to do next.

const INK := Color("150e0d")
const PANEL := Color("221817")
const LINE := Color("55413a")
const CREAM := Color("f6e8cf")
const MUTED := Color("d8c5b0")
const FAINT := Color("ab9682")
const EMBER := Color("ffb454")
const GOOD := Color("bcd48f")

const WOOD := Color("6b4a33")
const WOOD_D := Color("432e24")
const WOOD_L := Color("97704c")
const STONE := Color("8c6a58")
const STONE_D := Color("5c4238")
const STONE_L := Color("b99478")
const IRON := Color("3a3032")
const THATCH := Color("8a6b45")
const ROOF := Color("6e3f34")

const CLOAKS: Array[Color] = [Color("a8452f"), Color("4b6d80"), Color("8c7038"), Color("5d7a55"), Color("8a4f5c"), Color("bd7a3a"), Color("56607f"), Color("7e4a36"), Color("5f7f78"), Color("a88d58"), Color("6d4f6e"), Color("4a4442")]
const FLAMES: Array[Color] = [Color("ffa63d"), Color("5fc4ff"), Color("ff6d57"), Color("a9ea62"), Color("dd84ff"), Color("ffd05e"), Color("7c9aff"), Color("ff8a34"), Color("5eecc4"), Color("ffe04d"), Color("b985ff"), Color("86e27a")]

const SKINS: Array[Color] = [Color("f2d2b4"), Color("e3b58c"), Color("cf9a6e"), Color("b47d55"), Color("916041"), Color("7a5038"), Color("63422f")]
const HAIRS: Array[Color] = [Color("26201f"), Color("4a3226"), Color("7b4c2c"), Color("ad7a40"), Color("dab66f"), Color("a4482a"), Color("8d8a98"), Color("e2dedb")]

static var _glow: GradientTexture2D
static var _add: CanvasItemMaterial
static var _fire: ShaderMaterial
static var _plume: ShaderMaterial
static var _white: Texture2D


static func glow_tex() -> Texture2D:
	if _glow == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.18, 0.45, 0.72, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 0.95), Color(1, 1, 1, 0.48), Color(1, 1, 1, 0.15), Color(1, 1, 1, 0.035), Color(1, 1, 1, 0)])
		_glow = GradientTexture2D.new()
		_glow.gradient = g; _glow.fill = GradientTexture2D.FILL_RADIAL
		_glow.fill_from = Vector2(0.5, 0.5); _glow.fill_to = Vector2(1.0, 0.5)
		_glow.width = 128; _glow.height = 128
	return _glow


static func glow(at: Vector2, radius: float, c: Color, strength := 0.5) -> Sprite2D:
	if _add == null:
		_add = CanvasItemMaterial.new(); _add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var s := Sprite2D.new()
	s.texture = glow_tex(); s.material = _add; s.position = at
	s.scale = Vector2.ONE * radius / 64.0; s.modulate = Color(c, strength)
	return s


## Where a thing touches the ground.
static func shadow(at: Vector2, w: float, h: float, a := 0.62) -> Sprite2D:
	var s := Sprite2D.new(); s.texture = glow_tex(); s.position = at; s.scale = Vector2(w, h) / 92.0; s.modulate = Color(0.085, 0.035, 0.040, a); s.show_behind_parent = true; return s


static func _blank() -> Texture2D:
	if _white == null:
		var i := Image.create(4, 4, false, Image.FORMAT_RGBA8); i.fill(Color.WHITE); _white = ImageTexture.create_from_image(i)
	return _white


static func _quad(foot: Vector2, w: float, h: float, c: Color, m: Material) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = _blank(); s.material = m; s.modulate = c
	s.scale = Vector2(w, h) / 4.0; s.centered = true; s.offset = Vector2(0, -2); s.position = foot
	return s


static func fire(foot: Vector2, w: float, h: float, c := Color("ff9a3c")) -> Sprite2D:
	if _fire == null: _fire = ShaderMaterial.new(); _fire.shader = load("res://shaders/fire.gdshader")
	return _quad(foot, w, h, c, _fire)


static func plume(foot: Vector2, w: float, h: float, c := Color(0.80, 0.68, 0.62, 0.38)) -> Sprite2D:
	if _plume == null: _plume = ShaderMaterial.new(); _plume.shader = load("res://shaders/plume.gdshader")
	return _quad(foot, w, h, c, _plume)


static func set_motion(on: bool) -> void:
	var v := 1.0 if on else 0.0
	fire(Vector2.ZERO, 1, 1).free(); plume(Vector2.ZERO, 1, 1).free()
	_fire.set_shader_parameter("motion", v); _plume.set_shader_parameter("motion", v)


static func hash1(n: float) -> float:
	return fposmod(sin(n * 127.1) * 43758.5453, 1.0)
