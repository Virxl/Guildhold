class_name Person extends Node2D
## One small member of the guild. The parts are drawn once; only their positions move.

enum Job {WALK, HAMMER, HAUL, REST, GREET}
var job := Job.REST
var who := ""
var cloak := Color.WHITE
var speed := 26.0
var goal := 0.0
var wait := 0.0
var t := 0.0
var body: Art
var legs: Array[Art] = []
var arm: Art
var load_: Art
var lamp: Node2D
var flame: Sprite2D
var cape: Part             # hangs from the shoulders and follows late
var head: Part             # the face and what is on it; the back of the head belongs to the body
var pad: Part              # the shoulder over the arm
var slung: Part            # the weapon while the hands are busy
signal dressed


class Part extends Art:
	const STEEL: Array[Color] = [Color("aab6c8"), Color("8f9db4"), Color("c2ccd9"), Color("a2a7b4")]
	const GOLD := Color("e6b84f"); const EDGE := Color("1a1c2c"); const LEATHER := Color("6d472c")
	var kind := "": set = _kind
	func _kind(k: String) -> void: if k != kind: kind = k; queue_redraw()
	var c := Color.WHITE; var look := {}; var clasp := Pal.EMBER; var masked := false; var fine := false        # fine is for pictures; in the town a face is a few pixels wide
	var pull := 0.0: set = _pull        # how far the bow is drawn, or how bright the staff is, 0 to 1
	func _pull(x: float) -> void: if absf(x - pull) > 0.01 or (x == 0.0 and pull != 0.0): pull = x; queue_redraw()
	var gaze := 0.0: set = _gaze        # where the eyes look: -1 back over the shoulder, 1 far ahead
	func _gaze(x: float) -> void: if x != gaze: gaze = x; queue_redraw()
	func _init(k := "", col := Color.WHITE) -> void: kind = k; c = col
	## Each class has its own build: a ranger lean with long legs, a mage in a wide robe, a knight broad. Everything hangs from the shoulders.
	const BUILD: Array[Vector2] = [Vector2(0.92, 0.86), Vector2(1.0, 1.0), Vector2(1.17, 1.0), Vector2(1.0, 1.0)]
	func own() -> void: var b := BUILD[role()]; turn_to(Vector2(0, -19.4 * (1.0 - b.y)), 0.0, b)
	# true shapes instead of soft-edged ones, so a face is as sharp close up as from far away
	func dot(x: float, y: float, r: float, col: Color) -> void:
		var v := PackedVector2Array()
		for i in 20: v.append(Vector2(x, y) + Vector2.from_angle(i * TAU / 20) * r)
		flat_(v, col)
	func line(x1: float, y1: float, x2: float, y2: float, col: Color, w := 2.0) -> void: band_(PackedVector2Array([Vector2(x1, y1), Vector2(x2, y2)]), col, w, false)
	func role() -> int: return Person.role_of(look)
	func worn(slot: String) -> int: return Outfit.tier(look, slot)        # its tier, or 0. How it looks is in world/outfit.gd
	func steel() -> Color: return STEEL[int(look.get("tint", 0)) % 4]
	func _draw() -> void:
		if not look.get("gear") is Dictionary: begin(); _parts(); lay()        # one mesh, unless it wears things that are drawn by GearIcon
		else: _parts()
	func _parts() -> void:
		match kind:
			"body": _figure()
			"leg": _leg()
			"head": _head(false, 18.5); turn_to()
			"cape": Outfit.cape(self)
			"arm", "hat", "match": _sleeve(); _hand()
			"hammer": _sleeve(); line(-1, 7, 7.5, 7.5, Pal.WOOD_L, 1.6); box(6, 4.6, 3, 6, Pal.STONE_L); _hand()
			"sword", "gun": _sleeve(); _sword(); _hand()
			"bow": _sleeve(); _bow(); _hand()
			"staff": _staff(); _sleeve(); _hand()
			"shield": _shield()
			"pad": Outfit.pad(self)
			"slung": Outfit.slung(self)
			"belt": Outfit.belt(self)
			"rifle": line(-1.4, 9.6, 3.4, -15.0, Pal.WOOD_L, 1.1); poly([2.5, -14.6, 4.4, -14.2, 4.4, -19.4], Color("dbe4ee"))
			"keg": barrel(0, 5, 0.92, Color("8a5a38"))
			"crate": crate(-6, -1, 12, 9, Color("a87a50"))
			"sack": poly([-5.4, -2, -6.2, -5.4, -4.2, -9.0, -1.4, -10.2, -2.2, -12.4, 2.2, -12.4, 1.4, -10.2, 4.2, -9.0, 6.2, -5.4, 5.4, -2], Color("cdb488")); poly([1.4, -10.2, 4.2, -9.0, 6.2, -5.4, 5.4, -2, 1.6, -2, 2.6, -6], Color("a88e62")); line(-1.7, -10.3, 1.7, -10.3, Color("6b4a2c"), 0.8); dot(0, -5.6, 1.7, GOLD)
			"lantern": line(-1.0, 0.9, 0, 0, Pal.WOOD_L, 0.45); line(0, 0, 1.0, 0.9, Pal.WOOD_L, 0.45); poly([-1.9, 2.1, -0.9, 0.8, 0.9, 0.8, 1.9, 2.1], Color("3d3a48")); box(-1.6, 2.1, 3.2, 3.9, c.lerp(Color("7a4a24"), 0.25)); poly([-0.95, 5.8, -0.75, 4.1, 0.0, 2.6, 0.75, 4.1, 0.95, 5.8], c.lightened(0.55)); line(-1.6, 2.1, -1.6, 6.0, Color("3d3a48"), 0.4); line(1.6, 2.1, 1.6, 6.0, Color("3d3a48"), 0.4); box(-2.0, 5.9, 4.0, 0.75, Color("3d3a48"))


	func _leg() -> void:
		var knight := role() == 2; var boot := steel().darkened(0.12) if knight else Color("5a3a26"); var hose := Color("4a5268") if knight else [Color("5a5140"), Color("4b4a63"), Color("4a5268"), Color("5b4e44")][role()] as Color
		if worn("boots") > 0: poly([-1.5, 0, 1.5, 0, 1.35, 3.0, -1.35, 3.0], hose); Outfit.boot(self, worn("boots")); return
		poly([-2.0, 0, 2.0, 0, 2.0, 4.2, 3.9, 5.1, 3.9, 6.8, -2.2, 6.8, -2.1, 2.0], EDGE); poly([-1.5, 0, 1.5, 0, 1.35, 3.0, -1.35, 3.0], hose); poly([-1.6, 2.2, 1.6, 2.2, 1.5, 4.5, 3.4, 5.4, 3.4, 6.3, -1.2, 6.3, -1.7, 6.3], boot); line(-1.6, 2.5, 1.6, 2.5, boot.lightened(0.25), 0.7)
	func _hand() -> void: dot(0, 7.5, 1.6, EDGE); dot(0, 7.5, 1.15, Pal.SKINS[look.get("skin", 1)] if role() != 2 else (steel().lightened(0.12) if worn("armor") == 0 else Outfit.metal(worn("armor"))[1] as Color)); Outfit.ring(self)
	## Arms: cloth with a leather guard, a wide sleeve, or steel.
	func _sleeve() -> void:
		if role() == 1: poly([-2.0, -0.8, 2.0, -0.8, 3.0, 7.2, -2.9, 7.2], EDGE)
		else: poly([-2.0, -0.8, 2.0, -0.8, 1.9, 7.0, -1.9, 7.0], EDGE)
		if worn("armor") > 0: Outfit.sleeve(self, worn("armor")); return
		match role():
			1: poly([-1.5, -0.4, 1.5, -0.4, 2.5, 6.6, -2.4, 6.6], c.darkened(0.14)); poly([-1.5, -0.4, -0.5, -0.4, -0.9, 6.6, -2.4, 6.6], c.lightened(0.04)); poly([-2.3, 5.7, 2.4, 5.7, 2.5, 6.7, -2.4, 6.7], GOLD)
			2: var m := steel(); poly([-1.5, -0.4, 1.5, -0.4, 1.35, 6.6, -1.35, 6.6], m.darkened(0.16)); poly([-1.5, -0.4, -0.4, -0.4, -0.4, 6.6, -1.35, 6.6], m.lightened(0.10)); line(-1.4, 3.3, 1.4, 3.3, m.darkened(0.42), 0.5); oval(0.0, 0.2, 2.5, 2.1, EDGE); oval(0.0, 0.1, 2.15, 1.75, m); oval(-0.5, -0.4, 1.2, 0.8, m.lightened(0.34))
			_: var u := _tunic(); poly([-1.5, -0.4, 1.5, -0.4, 1.35, 6.4, -1.35, 6.4], u.darkened(0.18)); poly([-1.5, -0.4, -0.5, -0.4, -0.5, 6.4, -1.35, 6.4], u); box(-1.5, 3.8, 3.0, 2.6, LEATHER); box(-1.5, 3.8, 1.0, 2.6, LEATHER.lightened(0.16))
	func _tunic() -> Color: return [Color("b99a63"), Color("8f7a52"), Color("7d8560"), Color("a37f5a")][int(look.get("tint", 0)) % 4]


	# what they hold lies across the hand: with the arm forward it stands upright
	func _sword() -> void:
		if worn("weapon") > 0: Outfit.sword(self, worn("weapon")); return
		poly([1.6, 6.5, 14.4, 6.8, 16.6, 7.5, 14.4, 8.2, 1.6, 8.5], Color("dfe7f0")); poly([1.6, 7.5, 16.6, 7.5, 14.4, 8.2, 1.6, 8.5], Color("a3b0c4")); line(-2.6, 7.5, 1.4, 7.5, LEATHER, 1.2); poly([0.9, 4.7, 2.0, 4.7, 2.0, 10.3, 0.9, 10.3], GOLD); dot(-2.9, 7.5, 0.95, GOLD)
	func _bow() -> void:
		if worn("weapon") > 0: Outfit.bow(self, worn("weapon"), pull); return
		var v := PackedVector2Array(); var bend := 1.0 + 0.35 * pull
		for i in 15: var u := i / 7.0 - 1.0; v.append(Vector2(u * (10.0 - 1.2 * pull), 7.6 + 0.9 * (1.0 - absf(u)) - 3.4 * bend * u * u))
		band_(v, Color("4a2c1c"), 1.7, false); band_(v, Color("b97c45"), 0.8, false); line(-1.5, 7.9, 1.5, 7.9, GOLD, 2.0)
		var nock := Vector2(0, v[0].y - 6.2 * pull); band_(PackedVector2Array([v[0], nock, v[14]]), Color("f1ead6"), 0.4, false)
		if pull > 0.05: line(0, nock.y, 0, nock.y + 13.0, Color("d8b480"), 0.7); poly([-0.9, nock.y + 12.6, 0.9, nock.y + 12.6, 0, nock.y + 15.2], Color("dfe7f0")); poly([-0.9, nock.y, 0.9, nock.y, 0.7, nock.y + 2.4, -0.7, nock.y + 2.4], Color("e8e2d2"))
	func _staff() -> void:
		if worn("weapon") > 0: Outfit.staff(self, worn("weapon"), pull); return
		var gem := clasp.lerp(Color.WHITE, 0.25)
		if pull > 0.02: for q: Array in [[9.0, 0.10], [6.0, 0.18], [4.2, 0.30]]: oval(15.6, 7.5, q[0] * (0.5 + 0.5 * pull), q[0] * (0.5 + 0.5 * pull), Color(clasp, q[1] * pull))
		line(-14.4, 7.5, 13.0, 7.5, Color("4a2c1c"), 1.7); line(-14.2, 7.2, 13.0, 7.2, Color("9a6b40"), 0.7); poly([11.0, 6.3, 14.0, 4.6, 17.0, 4.4, 15.2, 5.5, 13.6, 6.8, 13.6, 8.2, 15.2, 9.5, 17.0, 10.6, 14.0, 10.4, 11.0, 8.7], GOLD); dot(15.6, 7.5, 2.0, gem.darkened(0.25)); dot(15.8, 7.3, 1.6, gem); dot(16.2, 6.9, 0.6, Color.WHITE)
	func _shield() -> void:
		if worn("armor") > 0: Outfit.shield(self, worn("armor")); return
		var m := steel(); poly([-5.6, -6.6, 0, -7.6, 5.6, -6.6, 5.4, 1.2, 3.4, 5.0, 0, 8.2, -3.4, 5.0, -5.4, 1.2], EDGE); poly([-5.1, -6.2, 0, -7.1, 5.1, -6.2, 4.9, 1.1, 3.0, 4.7, 0, 7.6, -3.0, 4.7, -4.9, 1.1], m.lightened(0.18)); poly([-4.0, -5.3, 0, -6.0, 4.0, -5.3, 3.8, 0.8, 2.4, 3.9, 0, 6.2, -2.4, 3.9, -3.8, 0.8], c.lightened(0.06)); poly([0, -6.0, 4.0, -5.3, 3.8, 0.8, 2.4, 3.9, 0, 6.2], c.darkened(0.16))
		match int(look.get("tint", 0)) % 3:
			0: poly([-0.8, -5.8, 0.8, -5.8, 0.8, 5.4, 0, 6.2, -0.8, 5.4], GOLD); poly([-3.9, -2.6, 3.9, -2.6, 3.9, -1.0, -3.9, -1.0], GOLD)
			1: poly([-3.8, -0.4, 0, -3.8, 3.8, -0.4, 3.5, 1.9, 0, -1.5, -3.5, 1.9], GOLD)
			_: poly([0, -4.2, 1.0, -1.5, 3.1, -1.2, 1.5, 0.3, 2.0, 2.7, 0, 1.4, -2.0, 2.7, -1.5, 0.3, -3.1, -1.2, -1.0, -1.5], GOLD)


	## Three-quarter view, facing right. Drawn so that it still holds up ten times this size.
	func _figure() -> void:
		own()
		if worn("armor") > 0 and role() != 3: Outfit.torso(self, worn("armor"))
		else: match role():
			1: _mage()
			2: _knight()
			3: _towner()
			_: _ranger()
		if not fine and role() in [1, 3]: band_(PackedVector2Array([Vector2(-6.1, -5.0), Vector2(-5.5, -14), Vector2(-3.7, -18.8)]), Color(1.0, 0.97, 0.86, 0.42), 0.5, true)
		own(); Outfit.amulet(self); turn_to()
	func _neck() -> void: poly([-1.1, -20.2, 1.7, -20.2, 1.9, -17.4, -1.4, -17.4], (Pal.SKINS[look.get("skin", 1)] as Color).darkened(0.20))


	func _ranger() -> void:
		var u := _tunic()
		poly([-4.6, -4.0, -6.1, -14.2, -4.0, -19.4, 4.0, -19.4, 5.8, -14.6, 6.4, -4.0], EDGE)
		# arrows behind the shoulder
		_quiver()
		_head(true); own()
		poly([-3.4, -4.6, -3.8, -14, -2.6, -18.7, 3.8, -18.7, 5.1, -14, 5.7, -4.6], u); poly([3.2, -18.7, 3.8, -18.7, 5.1, -14, 5.7, -4.6, 4.1, -4.6, 3.7, -13], u.darkened(0.2)); line(1.3, -8.0, 1.6, -4.6, u.darkened(0.28), 0.6); line(-3.3, -5.0, 5.6, -5.0, u.darkened(0.25), 0.8)
		line(-2.2, -17.6, 4.7, -10.0, LEATHER, 1.4); poly([-3.8, -10.0, 5.4, -10.0, 5.5, -8.1, -3.8, -8.1], LEATHER.darkened(0.12)); box(0.9, -10.2, 2.2, 2.3, GOLD); box(1.5, -9.6, 1.0, 1.1, LEATHER.darkened(0.3)); poly([3.0, -8.4, 5.3, -8.4, 5.4, -5.8, 3.2, -5.8], LEATHER.lightened(0.10))
		# the cloak over the near shoulder
		poly([-5.8, -9.6, -5.7, -14.4, -3.8, -19.0, 0.8, -19.0, -0.8, -14.6, -3.4, -8.6], c); poly([-5.8, -9.6, -5.7, -14.4, -3.8, -19.0, -2.6, -19.0, -4.4, -13.6, -4.9, -9.2], c.lightened(0.16)); line(0.6, -18.6, -0.9, -14.6, c.darkened(0.3), 0.5); line(-0.9, -14.6, -3.4, -8.7, c.darkened(0.3), 0.5)
		_neck(); poly([-4.0, -19.2, -1.6, -20.0, 3.0, -19.8, 4.5, -18.6, 3.0, -16.9, 0.6, -16.0, -2.4, -16.8], c.lightened(0.05)); poly([0.6, -16.0, 3.0, -16.9, 4.5, -18.6, 3.0, -18.4, 1.0, -17.2], c.darkened(0.2)); dot(1.2, -16.6, 0.95, GOLD)


	func _quiver() -> void:
		line(-6.6, -19.6, -3.6, -9.0, EDGE, 3.8); line(-6.6, -19.6, -3.6, -9.0, LEATHER, 2.9); for q: Array in [[-7.9, -23.2, Color("f0e8d6")], [-6.6, -24.0, Color("d8573f")], [-5.6, -22.8, Color("f0e8d6")]]: line(q[0], q[1], q[0] + 1.3, q[1] + 4.6, Color("caa36a"), 0.5); poly([q[0] - 0.8, q[1], q[0] + 0.7, q[1] - 0.4, q[0] + 1.4, q[1] + 2.0, q[0] - 0.1, q[1] + 2.4], q[2])


	func _mage() -> void:
		var dark := c.darkened(0.26)
		poly([-9.0, 0.5, -5.7, -13.4, -4.0, -19.4, 4.0, -19.4, 5.6, -13.4, 8.6, 0.5], EDGE); _head(true); own()
		poly([-8.4, 0, -5.3, -13.4, -3.7, -19.0, 3.8, -19.0, 5.2, -13.4, 8.0, 0], c); poly([-8.4, 0, -5.3, -13.4, -3.7, -19.0, -2.5, -19.0, -3.8, -13.0, -5.8, 0], c.lightened(0.16)); poly([3.0, -19.0, 3.8, -19.0, 5.2, -13.4, 8.0, 0, 5.2, 0, 3.9, -12.0], dark)
		# the front panel, a sash and a hem of gold
		poly([0.1, -18.6, 2.6, -18.6, 3.9, 0, -1.0, 0], c.lerp(Color("f1e6cc"), 0.72)); line(0.1, -18.6, -1.0, 0, GOLD, 0.6); line(2.6, -18.6, 3.9, 0, GOLD, 0.6); poly([-8.1, -1.5, 7.7, -1.5, 8.0, 0, -8.4, 0], GOLD); line(-2.9, -11.0, -4.4, -1.8, c.darkened(0.2), 0.5)
		poly([-5.0, -11.0, 5.3, -10.6, 5.4, -8.7, -5.1, -9.1], GOLD.darkened(0.22)); line(-5.0, -10.8, 5.3, -10.4, GOLD, 0.7); dot(1.5, -9.8, 1.3, GOLD); dot(1.5, -9.8, 0.8, clasp)
		_neck(); poly([-4.6, -18.6, -1.6, -20.0, 2.8, -19.8, 4.6, -18.4, 3.4, -16.6, 1.4, -15.6, -2.6, -16.6], dark); line(-4.3, -17.8, -2.6, -16.6, GOLD, 0.6); line(-2.6, -16.6, 1.4, -15.6, GOLD, 0.6); line(1.4, -15.6, 3.5, -16.7, GOLD, 0.6)


	## Somebody from the road or the town: a plain coat over a shirt, and nothing to fight with.
	func _towner() -> void:
		var u := _tunic(); poly([-6.2, -4.0, -5.7, -14.2, -4.0, -19.4, 4.0, -19.4, 5.6, -14.4, 6.2, -4.0], EDGE); _head(true); own()
		poly([-5.8, -4.4, -5.3, -14.2, -3.7, -19.0, 3.8, -19.0, 5.2, -14.2, 5.8, -4.4], c); poly([-5.8, -4.4, -5.3, -14.2, -3.7, -19.0, -2.4, -19.0, -3.8, -13.6, -4.2, -4.4], c.lightened(0.16)); poly([3.6, -19.0, 3.8, -19.0, 5.2, -14.2, 5.8, -4.4, 4.4, -4.4, 4.0, -13.0], c.darkened(0.24)); poly([0.0, -18.8, 2.8, -18.8, 3.0, -4.4, 0.4, -4.4], Color("ece0c4")); poly([-5.1, -9.8, 5.4, -9.8, 5.5, -7.9, -5.1, -7.9], LEATHER); box(0.9, -10.0, 1.9, 2.3, GOLD); line(-5.6, -4.9, 5.7, -4.9, u, 0.9)
		_neck(); poly([-3.6, -19.2, 3.8, -19.2, 3.0, -17.0, 1.4, -16.4, -2.4, -17.0], clasp.lerp(Color("e8dcc0"), 0.55))


	func _knight() -> void:
		var m := steel()
		poly([-4.6, -3.7, -5.1, -14.2, -4.0, -19.4, 4.0, -19.4, 5.9, -14.6, 6.4, -3.7], EDGE)
		_head(true); own()
		poly([-3.8, -10.0, 5.2, -10.0, 5.9, -4.2, -4.0, -4.2], c); poly([3.4, -10.0, 5.2, -10.0, 5.9, -4.2, 4.0, -4.2], c.darkened(0.25)); line(-4.0, -4.6, 5.8, -4.6, GOLD, 0.8); line(0.9, -9.0, 1.1, -5.0, c.darkened(0.22), 0.5)
		# the breastplate
		poly([-4.0, -9.4, -4.6, -14.0, -3.4, -18.8, 3.8, -18.8, 5.3, -14.0, 5.0, -9.4], m); poly([-4.0, -9.4, -4.6, -14.0, -3.4, -18.8, -1.6, -18.8, -2.6, -14.0, -2.2, -9.4], m.lightened(0.30)); poly([3.4, -18.8, 3.8, -18.8, 5.3, -14.0, 5.0, -9.4, 2.9, -9.4, 3.6, -14.0], m.darkened(0.26)); line(1.2, -17.6, 1.4, -10.0, m.darkened(0.22), 0.5); line(-3.9, -12.0, 5.0, -12.0, m.darkened(0.22), 0.5)
		poly([-4.2, -10.2, 5.2, -10.2, 5.2, -8.5, -4.2, -8.5], LEATHER.darkened(0.15)); box(0.4, -10.4, 2.1, 2.1, GOLD)
		oval(-4.3, -16.8, 2.9, 2.5, EDGE); oval(-4.3, -16.9, 2.5, 2.1, m); oval(-4.9, -17.5, 1.4, 1.0, m.lightened(0.36)); poly([-2.6, -19.6, 3.2, -19.6, 3.6, -17.7, 0.6, -16.9, -2.8, -17.7], m.darkened(0.12)); line(-2.7, -17.8, 0.6, -17.0, GOLD, 0.6); line(0.6, -17.0, 3.5, -17.8, GOLD, 0.6)


	func oval(x: float, y: float, rx: float, ry: float, col: Color) -> void:
		var v := PackedVector2Array()
		for i in 28: v.append(Vector2(x, y) + Vector2.from_angle(i * TAU / 28) * Vector2(rx, ry))
		flat_(v, col)
	## A band round the head from one angle to another (0 is right, a quarter is down), then back along the points given.
	func band(rx: float, ry: float, from: float, to: float, back: Array, col: Color, y := 0.0) -> void:
		var v := PackedVector2Array()
		for i in 25: v.append(Vector2(0, y) + Vector2.from_angle(lerpf(from, to, i / 24.0) * TAU) * Vector2(rx, ry))
		for i in range(0, back.size(), 2): v.append(Vector2(back[i], back[i + 1]))
		flat_(v, col)


	## The strip between two arcs, for everything that goes round a face.
	func ring_(out: Vector2, inner: Vector2, from: float, to: float, col: Color, y_in := 0.0, y_out := 0.0) -> void:
		var v := PackedVector2Array()
		for i in 25: v.append(Vector2(0, y_out) + Vector2.from_angle(lerpf(from, to, i / 24.0) * TAU) * out)
		for i in 25: v.append(Vector2(0, y_in) + Vector2.from_angle(lerpf(to, from, i / 24.0) * TAU) * inner)
		flat_(v, col)


	## What is on the head: the number that is saved means something for each class, so that a class always looks like itself.
	const HEADS: Array = [["bare", "hood", "cap", "hood2", "band"], ["bare", "wizard", "hood", "wizard2", "circlet"], ["bare", "helm", "plume", "wings", "circlet"], ["bare", "hood", "straw", "flat", "band"]]
	func headgear() -> String: return HEADS[role()][clampi(int(look.get("hat", 0)), 0, 4)]


	## The head by itself: round, looking at you and a little to the right. Two dots and a line, nothing else. Its middle is 0, 0 and it is about ten wide.
	func _head(behind: bool, up := 0.0) -> void:
		var skin := Pal.SKINS[look.get("skin", 1)]; var hair := Pal.HAIRS[look.get("tint", 1)]; var h: int = look.get("hair", 1); var beard: int = look.get("beard", 0); var low := hair.darkened(0.16); var t := worn("helmet"); var on: String = headgear() if t == 0 else ["hood", "wizard", "helm", "hood"][role()]; var cloth_ := c if t == 0 else Outfit.hood(self, t); var hooded := on.begins_with("hood"); var free := on in ["bare", "band", "circlet"]; var m := steel()
		turn_to(Vector2(0.3, -23.0 + up), 0.0, Vector2.ONE * 0.96)
		if behind:
			if t > 0: Outfit.head(self, t, true)
			if hooded:
				poly([-6.7, 0.6, -7.7, -3.6, -9.3, -8.9, -4.6, -7.9, 0.4, -7.0], EDGE); oval(0, 0, 6.9, 7.0, EDGE); poly([-6.3, 0.6, -7.2, -3.8, -8.5, -8.2, -4.4, -7.3, 0.4, -6.5], cloth_); oval(0, 0, 6.5, 6.6, cloth_); oval(0.4, 0.3, 5.6, 5.7, cloth_.darkened(0.55)); return
			if on == "plume": poly([1.6, -5.4, 0.8, -9.6, -3.4, -10.6, -7.6, -8.0, -8.6, -2.6, -7.6, 1.4, -6.0, -3.0, -3.6, -5.0], EDGE); poly([1.2, -5.4, 0.4, -9.1, -3.4, -10.1, -7.1, -7.7, -8.1, -2.6, -7.5, -0.4, -6.0, -3.6, -3.6, -5.2], c.lightened(0.10)); poly([-1.0, -9.3, -3.4, -10.1, -7.1, -7.7, -8.1, -2.6, -6.4, -6.4], c.lightened(0.28))
			if on == "wings": for x: float in [-1.0, 1.0]: poly([x * 4.6, -1.0, x * 8.4, -4.4, x * 9.0, -9.6, x * 6.6, -7.2, x * 4.4, -4.6], EDGE); poly([x * 4.8, -1.6, x * 8.0, -4.6, x * 8.6, -8.5, x * 6.6, -6.6, x * 4.6, -4.2], Color("f2ead8"))
			oval(0, 0, 5.4, 5.3, EDGE)
			if h == 3: oval(-0.2, 1.6, 6.3, 6.6, EDGE); oval(-0.2, 1.5, 5.9, 6.2, low)
			elif h == 5 and free: oval(-2.3, -5.2, 2.5, 2.3, EDGE); oval(-2.3, -5.2, 2.1, 1.9, low)
			elif h == 6: oval(0, 0.6, 5.9, 5.5, EDGE); oval(0, 0.5, 5.5, 5.1, low)
			return
		oval(0, 0, 4.9, 4.8, skin)
		# the face: two dots and a line, like a stickman
		if beard > 0: band(4.95, 5.0 if beard == 1 else 6.9, 0.045, 0.455, [-3.7, 2.2, -2.2, 3.3, 0.5, 3.75, 3.1, 3.3, 4.2, 2.2], hair)
		var black := Color("120c0c"); for x: float in [-1.2, 2.3]: oval(x + gaze * 1.35, 0.1, 0.62, 0.62, black)
		line(-0.6 + gaze * 1.1, 2.3, 1.7 + gaze * 1.1, 2.3, black, 0.46)
		# hair
		if h > 0:
			if not free or h in [1, 4, 5]: band(5.15, 5.2, 0.53, 1.0, [4.5, -1.3, 3.0, -2.5, 0.4, -2.75, -2.2, -1.9, -4.0, -0.2], hair)
			if free:
				match h:
					2:
						for i in 9: var v := Vector2.from_angle(lerpf(0.47, 1.03, i / 8.0) * TAU) * Vector2(4.7, 4.6); dot(v.x, v.y, 1.75, hair)
						for q: Array in [[-2.2, -3.0, 1.6], [0.3, -3.6, 1.7], [2.6, -3.1, 1.5]]: dot(q[0], q[1], q[2], hair)
					3: band(5.3, 5.3, 0.46, 1.03, [4.5, 0.2, 3.7, -1.4, 1.9, -2.9, 0.9, -4.0, -0.5, -2.7, -3.0, -1.4, -4.1, 0.6], hair)
					6: band(5.35, 5.3, 0.42, 1.08, [4.4, 1.6, 4.2, -0.8, 2.8, -2.0, 0.6, -2.4, -2.2, -2.0, -3.8, -0.8, -4.1, 1.6], hair)
			if h == 4: for i in 4: oval(-4.6 - 0.25 * i, 2.6 + 2.1 * i, 1.35 - 0.12 * i, 1.35, hair if i % 2 == 0 else low)
			elif h == 2 and not free and not hooded: for x: float in [-4.6, 4.6]: dot(x, -0.6, 1.3, hair)
		if t > 0: Outfit.head(self, t, false)
		else: match on:
			"hood", "hood2":
				var trim := GOLD if on == "hood2" or role() == 1 else c.lightened(0.24); ring_(Vector2(6.5, 6.6), Vector2(4.75, 4.6), 0.36, 1.14, c, 0.5); ring_(Vector2(6.5, 6.6), Vector2(5.5, 5.4), 0.42, 0.70, c.lightened(0.17)); ring_(Vector2(5.35, 5.2), Vector2(4.7, 4.55), 0.38, 1.12, trim, 0.5, 0.45)
			"cap":
				var felt := c.darkened(0.10); poly([-2.6, -5.0, -7.2, -11.2, -4.4, -11.6, -0.6, -5.6], EDGE); poly([-2.6, -5.2, -6.6, -10.8, -4.6, -11.0, -1.2, -5.8], Color("e9574a") if role() == 0 and c.r < 0.5 else Color("f4ecd8")); line(-2.0, -5.0, -5.5, -10.6, Color(0, 0, 0, 0.3), 0.4)
				poly([-5.6, -2.4, -5.0, -6.2, -1.6, -8.4, 2.4, -6.6, 5.4, -3.2], felt); poly([-5.6, -2.4, -5.0, -6.2, -1.6, -8.4, -2.4, -5.0, -2.8, -2.4], felt.lightened(0.18)); poly([-6.6, -1.4, -5.9, -3.9, 0, -4.4, 5.4, -3.9, 10.0, -1.8, 4.6, -2.2, -1.0, -2.4], felt.darkened(0.26)); line(-5.9, -3.8, 5.0, -3.9, felt.lightened(0.10), 0.5)
			"straw": oval(0.2, -2.6, 8.4, 1.9, EDGE); band(4.7, 5.6, 0.5, 1.0, [], Color("dcb867"), -2.6); band(4.7, 5.6, 0.5, 0.70, [-2.2, -2.8], Color("efd28c"), -2.6); poly([-4.8, -2.7, -4.6, -4.4, 4.6, -4.4, 4.8, -2.7], c); oval(0.2, -2.6, 8.0, 1.5, Color("e6c679"))
			"flat": poly([-6.2, -2.4, -7.0, -5.6, -3.0, -7.9, 3.0, -7.4, 6.0, -4.8, 5.0, -2.4], EDGE); poly([-5.7, -2.8, -6.5, -5.5, -2.9, -7.4, 2.9, -6.9, 5.5, -4.7, 4.7, -2.8], c.darkened(0.12)); poly([-5.7, -2.8, -6.5, -5.5, -2.9, -7.4, -1.0, -7.2, -3.0, -4.8, -3.2, -2.8], c.lightened(0.10)); poly([-5.4, -1.7, -5.2, -3.3, 4.9, -3.3, 5.1, -1.7], c.darkened(0.34))
			"band": ring_(Vector2(5.35, 5.5), Vector2(4.9, 3.6), 0.53, 0.97, c, -0.2, -0.1) if h == 0 else ring_(Vector2(5.5, 4.4), Vector2(5.3, 3.0), 0.52, 0.98, c, -0.4, -0.4); poly([-5.0, -1.4, -8.4, 1.2, -7.4, 2.4, -4.8, 0.0], c.darkened(0.2)); poly([-5.0, -1.6, -8.8, -1.0, -8.6, 0.6, -4.8, -0.2], c)
			"circlet": ring_(Vector2(5.45, 3.5), Vector2(5.3, 2.5), 0.52, 0.98, GOLD, -0.4, -0.5); poly([-0.8, -3.7, 0.5, -5.8, 1.8, -3.7], GOLD); oval(0.5, -3.4, 0.95, 1.05, GOLD.darkened(0.35)); oval(0.5, -3.4, 0.7, 0.8, clasp)
			"wizard", "wizard2":
				var felt := c.darkened(0.12); var bent := on == "wizard2"; var cone: Array = [-4.7, -3.0, -3.6, -7.6, -3.4, -10.4, -7.6, -9.4, -4.4, -12.8, -0.4, -12.2, 2.6, -8.4, 5.1, -3.0] if bent else [-4.7, -3.0, -3.0, -8.0, -1.2, -12.9, 0.6, -13.0, 3.2, -8.0, 5.1, -3.0]
				oval(0.2, -2.5, 9.0, 2.0, EDGE); poly(cone, felt); poly([-4.7, -3.0, -3.0, -8.0, -1.4, -12.4, -1.0, -8.0, -1.6, -3.0] if not bent else [-4.7, -3.0, -3.6, -7.6, -3.4, -10.4, -7.6, -9.4, -4.4, -12.8, -2.0, -8.0, -1.8, -3.0], felt.lightened(0.17)); poly([-4.7, -2.8, -4.3, -4.9, 4.4, -4.9, 5.1, -2.8], GOLD if bent else clasp.lerp(GOLD, 0.4)); oval(0.2, -2.8, 8.6, 1.5, felt.lightened(0.05)); poly([-4.9, -2.9, 5.2, -2.9, 4.6, -4.4, -4.5, -4.4], GOLD if bent else clasp.lerp(GOLD, 0.4)); if bent: box(0.6, -4.8, 1.9, 2.1, felt.darkened(0.3)); box(1.0, -4.4, 1.1, 1.3, GOLD)
			"helm", "plume", "wings":
				ring_(Vector2(5.8, 6.1), Vector2(4.6, 3.0), 0.44, 1.06, EDGE, -0.2); ring_(Vector2(5.45, 5.75), Vector2(4.7, 3.0), 0.44, 1.06, m, -0.5); ring_(Vector2(5.45, 5.75), Vector2(3.6, 4.0), 0.50, 0.74, m.lightened(0.32)); ring_(Vector2(5.45, 3.9), Vector2(4.75, 3.0), 0.46, 1.04, GOLD if on != "helm" else m.darkened(0.26), -0.5, -0.5); for x: float in [-1.0, 1.0]: poly([x * 5.5, -0.8, x * 5.2, 2.6, x * 3.7, 3.4, x * 4.5, -0.8], m.darkened(0.10) if x > 0.0 else m.lightened(0.08))
				poly([-0.1, -5.9, 1.1, -5.9, 1.3, -3.4, -0.3, -3.4], m.darkened(0.2) if on != "wings" else GOLD)
		if masked:        # a scarf over the nose, for whoever asks for it
			var cloth := c.darkened(0.2); band(5.1, 5.3, 0.0, 0.5, [-4.9, 0.7, -2.0, 1.5, 0.8, 1.15, 3.4, 1.4, 4.9, 0.7], cloth)


## The version with every detail, for a picture.
func fine() -> Person:
	for q in find_children("*", "", true, false): if q is Part: (q as Part).fine = true
	return self


## What a person looks like. Yours is chosen when you begin; the others have always looked the same. role is the class: 0 Ranger, 1 Mage, 2 Knight, and 3 for people who are not in the guild.
static func look_of(i: int) -> Dictionary:
	var all := [[1, 1, 1, 1, 0, 0], [0, 4, 5, 4, 0, 1], [4, 2, 0, 1, 1, 2], [1, 1, 6, 2, 2, 0], [3, 5, 0, 1, 0, 1], [2, 1, 2, 1, 2, 0], [5, 3, 0, 0, 0, 2], [1, 5, 4, 0, 0, 1], [3, 0, 0, 4, 1, 0], [0, 3, 7, 3, 0, 0], [4, 1, 6, 2, 2, 2], [2, 4, 1, 3, 0, 1]]
	var a: Array = all[i] if i < 12 else [int(Pal.hash1(i * 1.9) * 6.9), int(Pal.hash1(i * 2.7) * 6.9), int(Pal.hash1(i * 4.3) * 7.9), int(Pal.hash1(i * 6.1) * 4.9), int(Pal.hash1(i * 8.3) * 2.0), int(Pal.hash1(i * 9.7) * 2.99)]
	return {skin = a[0], hair = a[1], tint = a[2], hat = a[3], beard = a[4], role = a[5]}
## The class somebody is dressed as. A look from before the classes had clothes has none: its hat decides.
static func role_of(look: Dictionary) -> int: return clampi(int(look.role), 0, 3) if look.has("role") else [0, 0, 2, 1, 0][clampi(int(look.get("hat", 0)), 0, 4)]
const ARMS := ["bow", "staff", "sword", "arm"]        # what each class fights with


const HIP: Array[float] = [-7.5, -5.6, -5.6, -5.6]
const SHOULDER: Array[float] = [2.3, 2.5, 3.6, 2.5]


func setup(name_: String, col: Color, fire_col: Color, i: int, look := {}) -> Person:
	if look.is_empty(): look = look_of(i)
	add_child(Pal.shadow(Vector2(0, 0.6), 21, 5.5)); col = Color.from_hsv(col.h, minf(1.0, col.s * 1.18), minf(1.0, col.v * 1.10)); who = name_; cloak = col; t = i * 1.37; speed = 21.0 + Pal.hash1(i * 3.0) * 11
	var r := role_of(look); cape = Part.new("cape", col); cape.look = look; cape.position = Vector2(0, -18.5); add_child(cape)
	for x: float in [-1.0, 1.0]: var l := Part.new("leg", col); l.look = look; l.position = Vector2(x * [1.8, 2.0, 2.7, 2.0][r], HIP[r]); l.scale = Vector2([0.94, 1.0, 1.22, 1.0][r], [1.30, 1.0, 1.0, 1.0][r]); add_child(l); legs.append(l)
	body = Part.new("body", col); (body as Part).look = look; (body as Part).clasp = fire_col; add_child(body); head = Part.new("head", col); head.look = look; head.clasp = fire_col; head.position = Vector2(0, -18.5); body.add_child(head)
	arm = Part.new("arm", col); (arm as Part).look = look; (arm as Part).clasp = fire_col; arm.position = Vector2(SHOULDER[r], -15.5); add_child(arm)
	pad = Part.new("pad", col); pad.look = look; add_child(pad); slung = Part.new("belt" if role_of(look) == 2 else "slung", col); slung.look = look; slung.show_behind_parent = role_of(look) != 2; body.add_child(slung); _sling()
	if look.has("gear"): add_to_group(Outfit.GROUP)
	load_ = Part.new("crate"); load_.position = Vector2(7.4, -7.4); load_.visible = false; add_child(load_)
	lamp = Part.new("lantern", Color("ffc46b")); lamp.position = Vector2(-6.2, -13); lamp.scale = Vector2.ONE * 1.25; lamp.visible = false; add_child(lamp)
	lamp.add_child(Pal.glow(Vector2(0, 4), 15, Color("ffb454"), 0.42))
	flame = Pal.fire(Vector2(0, -26), 11, 17, fire_col); flame.visible = false; add_child(flame); flame.add_child(Pal.glow(Vector2(0, -2), 6, fire_col, 0.0))
	scale = Vector2.ONE * 1.32
	return self


func gear() -> Dictionary: return (body as Part).look.get("gear", {})
## Put on something else. gear is what Armory.gear() gives.
func dress(gear: Dictionary) -> void:
	(body as Part).look.gear = gear; for q in find_children("*", "", true, false): if q is Part: (q as Part).queue_redraw()
	_sling(); dressed.emit()
func _sling() -> void: slung.visible = (arm as Part).worn("weapon") > 0 and (arm as Part).kind in ["arm", "hammer", "hat", "match"] and role_of((body as Part).look) < 3; cape.pull = float((arm as Part).kind in ["arm", "hammer", "hat", "match"])


## One frame of a fight or a walk: what somebody does with their arms and legs. sit is for the saddle.
## "strike", "shoot" and "cast" are one blow each, again every `every` seconds (it lands at HIT of that); with once they wait for swing(). "block" holds the shield up.
const HIT := 0.5
var every := 1.1
var once := false
var arm2: Part
var guard: Part            # the shield
var kick := 0.0            # throws the arm back a moment
var beat := 0.0
var doing := ""
func swing() -> void: beat = 0.0
func pose(k: String, d: float, sit := false) -> void:
	t += d; kick = move_toward(kick, 0.0, d * 3.2); var held := (arm as Part).kind; var w := 0.0; var a := 0.1 * sin(t) + float({sword = -0.72, bow = -1.15, staff = -1.46}.get(held, 0.0)); var y := 0.35 * sin(t * 1.6); var lean := 0.0; var long := 0.80 if held == "staff" else 1.0; var spread := 0.0; var pull := 0.0; var up := 0.0; var a2 := 99.0; var flow := 0.03 * sin(t * 1.3); var nod := 0.0
	if k != doing: doing = k; beat = 0.0
	beat += d; if not once and beat > every: beat = fmod(beat, every)
	var u := minf(beat / maxf(every, 0.01), 1.0)
	match k:
		"run", "haul": w = sin(t * 15.0) * 0.85; y = -absf(cos(t * 15.0)) * 1.5; a = -0.85 if k == "haul" else (-w * 0.8 if held in ["arm", "hammer"] else a - w * 0.2); lean = 0.14; flow = 0.42 + 0.08 * sin(t * 30.0); nod = -0.05
		"climb": w = sin(t * 11.0) * 0.5; a = -2.7 + w * 0.5; lean = 0.04
		"reins": a = -1.12 + 0.12 * sin(t * 14.0); lean = 0.10; flow = 0.45 + 0.08 * sin(t * 14.0)
		"strike":
			# raised behind the head, down with the whole body, past the target and slowly home
			var back := smoothstep(0.0, 0.34, u) * (1.0 - smoothstep(0.40, HIT, u)); var hit := smoothstep(0.40, HIT, u) * (1.0 - smoothstep(0.72, 1.0, u)); var past := smoothstep(HIT, 0.62, u) * (1.0 - smoothstep(0.70, 1.0, u)); a = -0.9 - 2.0 * back + 0.30 * hit + 0.55 * past; lean = -0.12 * back + 0.20 * hit + 0.05 * past; y = -0.7 * back + 1.1 * hit; spread = 0.12 + 0.18 * back + 0.42 * hit; long = 1.0 + 0.14 * hit; flow = -0.10 * back + 0.42 * hit; nod = 0.08 * back - 0.05 * hit
		"shoot": pull = smoothstep(0.04, 0.40, u) if u < HIT else 0.0; a = -1.5 - (0.22 * (1.0 - smoothstep(HIT, 0.72, u)) if u >= HIT else 0.0) - kick * 0.4; lean = -0.03 - 0.03 * pull; spread = 0.22; a2 = -1.45 if u < HIT else (lerpf(-1.9, -3.5, smoothstep(HIT, 0.72, u)) if u < 0.76 else lerpf(-3.5, -1.45, smoothstep(0.76, 0.98, u))); flow += 0.16 * smoothstep(HIT, 0.56, u) * (1.0 - smoothstep(0.6, 0.9, u)); nod = -0.03 * pull
		"cast": var lift := smoothstep(0.0, 0.40, u) * (1.0 - smoothstep(0.42, HIT, u)); var out := smoothstep(0.42, HIT, u) * (1.0 - smoothstep(0.62, 1.0, u)); pull = maxf(smoothstep(0.05, 0.45, u) * (1.0 - smoothstep(HIT, 0.95, u)), 0.25); a = -1.30 - 0.75 * lift + 0.35 * out; long = 0.9 + 0.35 * lift + 0.2 * out; y = -1.2 * lift + 0.5 * out; lean = 0.10 * out - 0.04 * lift; spread = 0.12 + 0.2 * out; a2 = -0.9 - 1.3 * lift - 0.6 * out; flow = 0.30 * out - 0.06 * lift; nod = 0.07 * out - 0.09 * lift
		"block": up = 1.0; a = -0.35 + 0.05 * sin(t * 2.0); y = 1.5 + 0.8 * kick; spread = 0.45; lean = 0.05 - 0.22 * kick; flow = -0.12 * kick; nod = 0.12 * kick
		"aim": a = -2.85 + kick; long = 1.12
		"flee": w = sin(t * 17.0) * 0.9; y = -absf(cos(t * 17.0)) * 1.5; a = -2.42 + 0.16 * sin(t * 17.0); long = 1.28; lean = 0.10; flow = 0.42 + 0.08 * sin(t * 34.0)
		"up": a = -2.42 + 0.07 * sin(t * 9.0); long = 1.28
		"cheer", "hat": a = -2.55 + 0.42 * sin(t * 10.0); long = 1.2; y = -absf(sin(t * 5.0)) * 1.4
		"give": a = -1.7; long = 1.1
		"kneel": y = 3.2; spread = 1.0; a = -0.9; lean = 0.14
		"duck": y = 4.0; spread = 1.05; a = -2.5; lean = 0.20
	var both := k in ["up", "duck", "flee"] or a2 < 50.0
	if both: _far()
	if arm2: arm2.visible = both; arm2.rotation = a2 if a2 < 50.0 else -a; arm2.scale.y = 1.0 if a2 < 50.0 else long; arm2.position = Vector2(-2.5 if a2 > 50.0 else 0.4, -15.5 + y)
	if guard: guard.position = Vector2(-4.6, -9.4 + y).lerp(Vector2(7.6, -13.0 + y), up) + Vector2(-2.6 * kick * up, 0); guard.rotation = -0.10 * (1.0 - up); guard.scale = Vector2(lerpf(0.86, 1.06, up), lerpf(0.90, 1.12, up))
	(arm as Part).pull = pull
	if k == "stand": _glance()
	else: head.gaze = 0.0
	_stance(y, 0.0, flow, nod); arm.rotation = a; arm.scale.y = long; for l in legs: l.position.y = HIP[role_of((body as Part).look)]
	legs[0].visible = not sit; legs[0].rotation = w + spread; legs[1].rotation = -0.5 if sit else -w - spread; rotation = lean * signf(scale.x)
func _far() -> void: if arm2 == null: arm2 = Part.new("arm", cloak); arm2.look = (arm as Part).look; add_child(arm2); move_child(arm2, body.get_index())
## The upper body: how high, how far it leans, how far the cape trails, and how the head is held. It breathes on its own.
func _stance(y: float, lean: float, trail: float, nod: float) -> void:
	var br := 1.0 + 0.011 * sin(t * 1.9); body.position.y = y; body.rotation = lean; body.scale.y = br; pad.position.y = y; pad.rotation = lean; pad.scale.y = br
	arm.position = Vector2(SHOULDER[role_of((body as Part).look)], -15.5 * br).rotated(lean) + Vector2(0, y); cape.position = Vector2(0, -18.5 * br).rotated(lean) + Vector2(0, y); cape.rotation = trail; cape.skew = -trail * 0.35; head.rotation = nod
## Now and then a look over the shoulder, or ahead. Only the face is drawn again, and only when it changes.
func _glance() -> void: var q := fmod(t * 0.11 + Pal.hash1(float(who.length()) + speed), 1.0); head.gaze = -1.6 if q > 0.30 and q < 0.44 else 0.7 if q > 0.72 and q < 0.84 else 0.0
## What is in their hands: "arm" for nothing, "sword", "bow", "staff", or "shield", which is a sword in one hand and a shield on the other arm.
func hold(k: String) -> void:
	var with := k == "shield"; (arm as Part).kind = "sword" if with else k; (arm as Part).pull = 0.0; _sling()
	if with and guard == null: guard = Part.new("shield", cloak); guard.look = (arm as Part).look; add_child(guard); guard.position = Vector2(-4.6, -9.4); guard.scale = Vector2(0.86, 0.90)
	if guard: guard.visible = with
## The weapon of their class in hand, standing ready.
func armed() -> Person: var r := role_of((body as Part).look); hold("shield" if r == 2 else ARMS[r]); pose("stand", 0.0); return self


## A scarf over the nose, and down again.
func mask(on: bool) -> void:
	if (body as Part).masked != on: (body as Part).masked = on; head.masked = on; head.queue_redraw()


## What they carry: a crate or a barrel held in front, or a sack over the shoulder.
func carry(what: String) -> void: (load_ as Part).kind = what; load_.position = Vector2(7.4, -7.4) if what != "sack" else Vector2(-6.4, -7.6); load_.rotation = 0.0 if what != "sack" else -0.16; load_.show_behind_parent = what == "sack"


func set_job(j: Job) -> void:
	job = j; load_.visible = j == Job.HAUL
	(arm as Part).kind = "hammer" if j == Job.HAMMER else "arm"; arm.queue_redraw(); _sling()


func step(d: float) -> void:
	t += d
	var moving := job in [Job.WALK, Job.HAUL, Job.GREET] and absf(goal - position.x) > 1.5
	var hip := HIP[role_of((body as Part).look)]; if arm2: arm2.visible = moving
	if moving:
		var s := signf(goal - position.x); position.x += s * minf(speed * d, absf(goal - position.x)); scale.x = absf(scale.x) * s
		# one foot carries, the other is lifted past it; the arms go against the legs
		var ph := t * speed * 0.34; var w := sin(ph); var v := cos(ph); var wide := 0.46 if hip < -6.0 else 0.55; legs[0].rotation = w * wide; legs[1].rotation = -w * wide; legs[0].position.y = hip - 1.1 * maxf(0.0, -v); legs[1].position.y = hip - 1.1 * maxf(0.0, v)
		_stance(-absf(v) * 0.9, 0.04 + 0.015 * sin(ph * 2.0), 0.13 + 0.05 * sin(ph * 2.0 - 0.9), -0.03 - 0.02 * sin(ph * 2.0 - 0.5)); head.gaze = 0.0; _far(); arm2.visible = true; arm2.position = Vector2(-1.6, -15.5 + body.position.y); arm2.scale.y = 1.0
		arm.rotation = -0.85 if job == Job.HAUL else -w * 0.5 - 0.06; arm2.rotation = -0.72 if job == Job.HAUL else w * 0.5 - 0.06
	else:
		for l in legs: l.rotation = 0; l.position.y = hip
		var y := 0.0; var lean := 0.0; var trail := 0.025 * sin(t * 1.3); var nod := 0.015 * sin(t * 0.9)
		match job:
			Job.HAMMER: var u := fmod(t * 1.15, 1.0); var down := smoothstep(0.55, 0.68, u) if u < 0.75 else 1.0 - smoothstep(0.75, 1.0, u); arm.rotation = lerpf(-2.6, -0.85, down); lean = lerpf(-0.04, 0.09, down); y = 0.5 * down; trail += 0.08 * down; nod = 0.05 * down; head.gaze = 0.0
			Job.GREET: arm.rotation = -2.2 + sin(t * 5) * 0.3
			_: arm.rotation = 0.06 * sin(t * 1.9 - 0.4); lean = 0.012 * sin(t * 0.7); _glance()
		_stance(y, lean, trail, nod)


## A picture of somebody, sharp at any size. Drawn once.
class Portrait extends TextureRect:
	var view := SubViewport.new(); var who: Person; var zoom := 4.0; var foot := Vector2.ZERO; var _turn := 0
	func _init(z: Vector2, scale_: float, at: Vector2) -> void: custom_minimum_size = z; zoom = scale_; foot = at; expand_mode = EXPAND_IGNORE_SIZE; mouse_filter = MOUSE_FILTER_IGNORE; view.disable_3d = true; view.transparent_bg = true; view.size = Vector2i(z * 3.0); add_child(view); texture = view.get_texture()
	func show_person(p: Person, light := 0.6, detail := true) -> void:
		p.dressed.connect(_again)
		if who: who.queue_free(); texture = view.get_texture()
		who = p.fine() if detail else p; p.scale = Vector2.ONE * zoom * 3.0; p.position = foot * 3.0; p.lamp.modulate = Color(1, 1, 1, 1); (p.lamp.get_child(0) as Sprite2D).modulate.a = light * 0.4; view.add_child(p); view.render_target_update_mode = SubViewport.UPDATE_ONCE; _smooth()
	func _again() -> void: view.render_target_update_mode = SubViewport.UPDATE_ONCE; _turn += 1; _smooth()
	## Made smaller step by step, so that eyes and mouths keep soft edges at every window size.
	func _smooth() -> void:
		if DisplayServer.get_name() == "headless" or not is_inside_tree(): return
		var had := who; var n := _turn; await RenderingServer.frame_post_draw; await RenderingServer.frame_post_draw
		if who != had or n != _turn: return
		var m := view.get_texture().get_image(); if m == null or m.is_empty() or m.is_invisible(): return
		m.fix_alpha_edges(); m.generate_mipmaps(); texture = ImageTexture.create_from_image(m); texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
