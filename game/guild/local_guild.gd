class_name LocalGuild extends GuildLink
## A clan kept on this PC, inside the character's save. Its only member is the player: nobody is made up. Finding, joining and inviting wait for an online link.


func can(what: String) -> bool: return what == "skill" or super(what)
func send(op: String, a: Dictionary, now: float) -> Dictionary:
	if guild == null: return GuildState._no("not_member")
	var out := guild.act(me, op, a, now)
	if op == "leave" and out.ok: kept.append_array(guild.owed.get(me, [])); guild = null
	if out.ok: changed.emit()
	return out
func create(profile: Dictionary, name_: String, colour: int, crest: int, now: float) -> Dictionary:
	if has(): return GuildState._no("already")
	guild = GuildState.found(me, profile, name_, colour, crest, now); changed.emit(); return {ok = true}
