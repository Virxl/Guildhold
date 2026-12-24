extends SceneTree
## Whether the address in guild.json answers. Says nothing about who we are: it only opens a connection.
func _init() -> void: run()
func run() -> void:
	await process_frame; var w := WebSocketPeer.new(); var a := str(GuildState.data.server); w.connect_to_url(a); var end := Time.get_ticks_msec() + 9000; while w.get_ready_state() == WebSocketPeer.STATE_CONNECTING and Time.get_ticks_msec() < end: w.poll(); OS.delay_msec(20)
	var yes := w.get_ready_state() == WebSocketPeer.STATE_OPEN; w.close(); print("RESULT 2 checks, %d failed" % (int(not yes) + int(OnlineGuild.address != ""))); quit(0 if yes else 1)
