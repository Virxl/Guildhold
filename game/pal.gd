class_name Pal
## Every colour and shared look in the game. Deep navy panels with thin gold edges and cream words.
## EMBER, the one bright gold, only marks what you can do now. Finished is GOOD (green), the best buy is BEST (blue), locked is grey.

const INK := Color("0b1020")         # the darkest: behind everything
const DEEP := Color("0a0f1e")        # the groove of a bar, a field to write in
const INSET := Color("0b1122")       # what is cut into a card: a price, a count, a list
const PAGE := Color("0f152a")        # behind a page
const PANEL := Color("161f39")       # a panel
const CARD := Color("1f2a4d")        # a card on it
const RAISED := Color("2c3b6e")      # a card that comes first, or that you have chosen
const HOVER := Color("2a3862")       # and under the mouse
const LINE := Color("3f4d7a")        # a thin edge
const SOFT := Color("33406a")        # and a quieter one, around the many cards of a page
const GOLD := Color("c9a662")        # the thin gold edge of what matters
const GOLD_D := Color("7f7050")      # the same, quieter
const GOLD_L := Color("f3dda8")      # gold words
const CREAM := Color("f7efdc")
const MUTED := Color("c6cde0")
const FAINT := Color("97a2c0")
const EMBER := Color("ffc24a")
const ON := Color("2b1b04")          # words on bright gold
const ON_2 := Color("553a0c")        # and the smaller ones
const GOOD := Color("9fdc8a")
const BEST := Color("7fc6ff")
## Each page has a colour of its own: a little light at its top, and its picture in the menu.
const AREAS := {yard = Color("e2a548"), company = Color("5fb98a"), raid = Color("e0685a"), gear = Color("62a0ee"), goals = Color("a98af0"), settings = Color("8fa0c8")}

const WOOD := Color("6b4a33")
const WOOD_D := Color("432e24")
const WOOD_L := Color("97704c")
const STONE := Color("8a93a3")
const STONE_D := Color("59637a")
const STONE_L := Color("bcc4d0")
const IRON := Color("343b4c")
const THATCH := Color("c09a55")
const ROOF := Color("3f6ea3")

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


static func area(k: String) -> Color: return AREAS.get(k, AREAS.settings)


static func set_motion(on: bool) -> void:
	Kit.motion = on
	var v := 1.0 if on else 0.0
	fire(Vector2.ZERO, 1, 1).free(); plume(Vector2.ZERO, 1, 1).free()
	_fire.set_shader_parameter("motion", v); _plume.set_shader_parameter("motion", v)


static func hash1(n: float) -> float:
	return fposmod(sin(n * 127.1) * 43758.5453, 1.0)
