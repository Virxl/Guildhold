class_name RaidPanel extends VBoxContainer
## The Raid page. What is on it follows the raid of the guild: no guild yet, a boss to pick (RaidBoard), supplies to gather (RaidReady), or the fight (RaidFight).
## Everything fits the room there is without scrolling. The page is built again only when it is about something else; all other changes happen in place.

const HEAD := 36.0

var raid: Raid
var panels: Panels
var room := Vector2.ZERO        # what the page may take up
var small := false              # the strip has less height
var stale := false
var was := []
var u: Dictionary = GuildState.data.raid
static var shown := 0.0         # the raid whose start you have seen


func _init(r: Raid, p: Panels) -> void:
	raid = r; panels = p; room = p.page - Vector2(0, 18 if p.fixed != Vector2.ZERO else 0); small = room.y < 600.0; var gap := 12 if not small else 8; add_theme_constant_override("separation", gap); custom_minimum_size.x = room.x; size_flags_horizontal = SIZE_EXPAND_FILL; var left := room - Vector2(0, HEAD + gap); was = _now()
	match raid.phase():
		"none": _top(u.title); _none(left)
		"pick": _top(u.pick, u.pick_sub); add_child(RaidBoard.new(raid, panels, left, small))
		"prepare": _top(u.prepare, u.prepare_sub); add_child(RaidReady.new(raid, panels, left, small))
		"fight": var g := raid.state(); var fresh: bool = g.raid.hits.is_empty() and shown != float(g.raid.at); shown = float(g.raid.at); _top(u.fight); add_child(RaidFight.new(raid, panels, left, small, fresh))
	panels.live.append(_check)


## What the page is about. When this changes it is built again, once.
func _now() -> Array:
	var g := raid.state(); if g == null: return [raid.phase(), raid.open()]
	return [raid.phase(), g.raid.get("at", 0.0), g.members.size() > 1, g.officer(raid.guild().link.me), g.level() if g.raid.is_empty() else 0, raid.game.road.size()]
func _check() -> void: if not stale and was != _now(): stale = true; panels.open.call_deferred("raid")


func _top(title: String, sub := "") -> void:
	var h := Kit.row(16); h.custom_minimum_size.y = HEAD; add_child(h); var t := Kit.text(title, 26, Pal.CREAM, "serif"); t.size_flags_vertical = SIZE_SHRINK_CENTER; h.add_child(t)
	if sub != "": var s := RaidBits.grow(RaidBits.short(Kit.text(sub, 15, Pal.MUTED))); s.size_flags_vertical = SIZE_SHRINK_CENTER; h.add_child(s)
	else: h.add_child(Kit.push())
	if raid.phase() in ["prepare", "fight"] and raid.state().officer(raid.guild().link.me): h.add_child(Off.new(raid, func() -> void: panels.wants.emit("guild", ["stop", {}]); panels.refresh()))
	if panels.fixed == Vector2.ZERO: var x := Kit.Icon.new("close", "Close"); x.pressed.connect(panels.shut); h.add_child(x)


## Before there is a guild: what raids are, and the way to one.
func _none(left: Vector2) -> void:
	var gap := get_theme_constant("separation"); var low := 118.0 if not small else 92.0; var hero := RaidBits.Hero.new(raid, 0, Vector2(left.x, left.y - low - gap), 460.0, 0.0, RaidBits.people(raid)); add_child(hero); hero.pic.put(1.0); var name_: Label = hero.words.get_child(0); name_.text = u.none
	var l := RaidBits.shade(Kit.wrap(u.none_sub, 18 if not small else 16)); l.custom_minimum_size.x = 380; hero.words.add_child(l); hero.words.add_child(Kit.gap(0, 10)); var ok := raid.open(); var b := Kit.button(GuildState.data.ui.make if ok else raid.words.ui.small % maxi(1, Game.CLAN_FROM - raid.game.upgrades()), "go" if ok else "wait", 20 if ok else 16); b.disabled = not ok; b.custom_minimum_size = Vector2(260, 56 if not small else 46); b.size_flags_horizontal = SIZE_SHRINK_BEGIN; b.pressed.connect(func() -> void: panels.wants.emit("page", "company")); hero.words.add_child(b)
	var h := Kit.row(gap); h.custom_minimum_size.y = low; add_child(h)
	for i in 3:
		var q := RaidBits.board(3, small); h.add_child(q[0]); var r := Kit.row(14); r.size_flags_vertical = SIZE_EXPAND_FILL; q[1].add_child(r); r.add_child(PageBits.Medal.new(["horses", "bags", "guns"][i], 46.0)); var v := Kit.col(1); v.size_flags_vertical = SIZE_SHRINK_CENTER; RaidBits.grow(v); r.add_child(v); v.add_child(Kit.text("%d. %s" % [i + 1, u.none_steps[i][0]], 17, Pal.CREAM, "bold")); var w := Kit.wrap(u.none_steps[i][1], 14, Pal.MUTED); w.custom_minimum_size.x = floorf((left.x - gap * 2) / 3.0) - 96.0; v.add_child(w)        # its width is known at once: a narrow first try would be so tall that the page scrolls


## Ends the raid, but only when you say so twice.
class Off extends HBoxContainer:
	var act: Callable; var raid: Raid
	func _init(r: Raid, f: Callable) -> void: act = f; raid = r; add_theme_constant_override("separation", 8); _ask(false)
	func _ask(sure: bool) -> void:
		var u: Dictionary = GuildState.data.raid; for c in get_children(): remove_child(c); c.queue_free()
		if not sure: var b := _one(u.stop, "quiet"); b.tooltip_text = u.stop_tip; b.pressed.connect(_ask.bind(true)); return
		var g := raid.state(); var now := raid.guild().now(); var after: String = u.stop_again if int(g.raid.quarters) == 0 else u.stop_wait % Perks.about(GuildState.week_start(maxi(GuildState.week_of(now), g.raid_week) + 1) - now)
		var l := Kit.text(u.stop_sure + "  " + after, 15); l.size_flags_vertical = SIZE_SHRINK_CENTER; l.tooltip_text = u.stop_tip; add_child(l); _one(u.stop, "soft").pressed.connect(act); _one(u.stop_keep, "soft").pressed.connect(_ask.bind(false))
	func _one(s: String, kind: String) -> Button: var b := Kit.button(s, kind, 14); b.size_flags_vertical = SIZE_SHRINK_CENTER; add_child(b); return b
