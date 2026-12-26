class_name UpdateCard extends Control
## On the title, while a new version comes in: how far it is, and a button for those who would rather play first.

var u := Updater.one
var w: Dictionary = Hud.words.update
var box: PanelContainer
var title := Kit.text("", 30, Pal.CREAM, "serif")
var line := Kit.text("", 16, Pal.CREAM)
var small := Kit.wrap("", 14, Pal.MUTED)
var bar := Control.new()
var yes: Button
var no: Button
var start: Start
var leaving := false


func setup(on: Start) -> void:
	start = on; set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_STOP; visible = false; z_index = 5
	var dark := ColorRect.new(); dark.color = Color(0.02, 0.03, 0.08, 0.72); dark.mouse_filter = MOUSE_FILTER_IGNORE; add_child(dark); dark.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var mid := CenterContainer.new(); mid.mouse_filter = MOUSE_FILTER_IGNORE; add_child(mid); mid.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	box = PanelContainer.new(); box.add_theme_stylebox_override("panel", Start.board()); box.custom_minimum_size.x = 540; mid.add_child(box); var v := Kit.col(12); box.add_child(Kit.pad(v, 28, 22, 28, 24))
	v.add_child(title); v.add_child(line); bar.custom_minimum_size.y = 16; bar.draw.connect(func() -> void: PageBits.bar(bar, Rect2(Vector2.ZERO, bar.size), u.share(), Pal.GOLD)); v.add_child(bar); v.add_child(small)
	var h := Kit.row(12); v.add_child(h); h.add_child(Kit.push()); no = Kit.button("", "soft", 16); yes = Kit.button(w["get"], "go", 16); for b: Button in [no, yes]: b.custom_minimum_size = Vector2(130, 42); h.add_child(b)
	no.pressed.connect(func() -> void: u.later = true; hide()); yes.pressed.connect(func() -> void: OS.shell_open(u.page()); if Updater.tells: u.later = true; hide())
	u.changed.connect(_look); _look()


## It only comes up over the title. Whoever is already making a character or playing is left alone.
func _look() -> void:
	if u.later or leaving: return
	var stuck := u.state == Updater.STUCK
	if u.state not in [Updater.LOADING, Updater.READY, Updater.STUCK]: visible = false; return
	if start.page != "title": u.later = true; visible = false; return
	var was := visible; visible = true; yes.visible = stuck; bar.visible = not stuck; no.text = w.not_now if stuck else w.play; title.text = w.out if stuck else w.title; small.text = w.stuck_phone if stuck and Updater.tells else w.stuck if stuck else w.how
	line.text = w.version % u.version; if not was: no.grab_focus.call_deferred()
	if u.state == Updater.READY: leaving = true; line.text = w.restart; no.visible = false; small.visible = false; bar.queue_redraw(); await get_tree().create_timer(0.9).timeout; if u.restart(): get_tree().quit() 
	if leaving and u.state == Updater.FAILED: leaving = false; visible = false


func _process(_d: float) -> void:
	if not visible or u.state != Updater.LOADING: return
	var most := float(u.news.size) / 1e6; line.text = w.loading % [u.version, roundi(most * u.share()), roundi(most)]; bar.queue_redraw()
