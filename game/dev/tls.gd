extends SceneTree
## Which certificates let us reach the clan server: with those of this PC, with this PC's but without the one the server needs, and with our own.
func go(o: TLSOptions) -> String:
	var w := WebSocketPeer.new(); w.connect_to_url(str(GuildState.data.server), o); var end := Time.get_ticks_msec() + 8000
	while w.get_ready_state() == WebSocketPeer.STATE_CONNECTING and Time.get_ticks_msec() < end: w.poll(); await process_frame
	var out := "connected" if w.get_ready_state() == WebSocketPeer.STATE_OPEN else "NOT connected"; w.close(); return out
func _init() -> void: run()
func run() -> void:
	await process_frame; var all := OS.get_system_ca_certificates(); var parts := all.split("-----END CERTIFICATE-----"); print("system roots: ", parts.size() - 1); print("RESULT default: ", await go(null))
	var need: Array = OS.get_cmdline_user_args(); var skip := FileAccess.get_file_as_string(need[0]).replace("\r", "").replace("\n", "") if need.size() else ""; var less := ""; var gone := 0
	for p in parts:
		var b := p.replace("\r", "").replace("\n", "").strip_edges(); if b == "": continue
		var core := b.trim_prefix("-----BEGIN CERTIFICATE-----"); if skip.contains(core.left(400)): gone += 1; continue
		less += p.strip_edges() + "\n-----END CERTIFICATE-----\n"
	var x := X509Certificate.new(); print("left out ", gone, " load ", x.load_from_string(less)); print("RESULT without ISRG: ", await go(TLSOptions.client(x)))
	print("RESULT without ISRG, with ours: ", await go(Roots.trust(less))); print("RESULT an empty PC: ", await go(Roots.trust(""))); print("RESULT broken store: ", await go(Roots.trust("-----BEGIN CERTIFICATE-----\nxx\n-----END CERTIFICATE-----\n"))); print("RESULT this PC: ", await go(Roots.trust()))
	quit()
