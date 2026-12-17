extends RefCounted
## Save/load for a run in progress. One JSON file in user:// so a phone that
## kills the app keeps the souls, the quest and where you were standing.

const PATH := "user://avalon_save.json"
const VERSION := 1


static func has_save() -> bool:
	return FileAccess.file_exists(PATH)


static func clear() -> void:
	if has_save():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))


static func save_game(game: Node) -> bool:
	var p: Node3D = game.get("player")
	if p == null:
		return false
	var q: Node = game.get("quests")
	var sheet: RefCounted = game.get("stats")
	var tree: RefCounted = game.get("skills")
	var data := {
		"version": VERSION,
		"souls": int(game.get("souls")),
		"upgrades": int(game.get("upgrades")),
		"stats": sheet.to_dict() if sheet != null else {},
		"skills": tree.to_dict() if tree != null else {},
		"pos": [p.global_position.x, p.global_position.y, p.global_position.z],
		"hp": float(p.get("hp")),
		"max_hp": float(p.get("max_hp")),
		"stamina": float(p.get("stamina")),
		"mana": float(p.get("mana")),
		"estus": int(p.get("estus")),
		"resin": int(p.get("resin")),
		"shards": int(game.get("shards")),
		"blade_level": int(p.get("blade_level")),
		"kindles": int(game.get("kindles")),
		"hollows": int(game.get("hollows")),
		"estus_shards": int(game.get("estus_shards")),
		"secret_open": bool(game.get("secret_open")),
		"secret_taken": bool(game.get("secret_taken")),
		"mimic_dead": bool(game.get("mimic_dead")),
		"rings": game.get("rings_found"),
		"ring": str(game.get("ring_equipped")),
		"far_fire": bool(game.get("far_fire_found")),
		"quest": {
			"progress": int(q.get("progress")) if q != null else 0,
			"kills": int(q.get("kills")) if q != null else 0,
			"completed": (q.get("completed") as Dictionary).keys() if q != null else [],
		},
	}
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(data))
	f.close()
	return true


static func load_game(game: Node) -> bool:
	if not has_save():
		return false
	var f := FileAccess.open(PATH, FileAccess.READ)
	if f == null:
		return false
	var text := f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	var data: Dictionary = parsed
	var p: Node3D = game.get("player")
	if p == null:
		return false
	var pos: Array = data.get("pos", [])
	if pos.size() == 3:
		p.global_position = Vector3(float(pos[0]), float(pos[1]), float(pos[2]))
	# Stats first: the sheet decides max HP/stamina/focus, and the saved bar
	# values are only meaningful once the caps are in place.
	var sheet: RefCounted = game.get("stats")
	var saved_stats = data.get("stats", {})
	if sheet != null and saved_stats is Dictionary and not (saved_stats as Dictionary).is_empty():
		sheet.from_dict(saved_stats)
	game.set("upgrades", int(data.get("upgrades", 0)))
	if p.has_method("refresh_stats") and sheet != null:
		p.set("bonus_hp", 10.0 * int(data.get("upgrades", 0)))
		p.bind_stats(sheet)
	var tree: RefCounted = game.get("skills")
	var saved_skills = data.get("skills", {})
	if tree != null and saved_skills is Dictionary:
		tree.from_dict(saved_skills)
		if p.has_method("bind_skills"):
			p.bind_skills(tree)
	if p.has_method("set"):
		var mhp := float(p.get("max_hp")) if sheet != null else float(data.get("max_hp", p.get("max_hp")))
		p.set("max_hp", mhp)
		p.set("hp", minf(float(data.get("hp", mhp)), mhp))
		p.set("stamina", float(data.get("stamina", p.get("max_stamina"))))
		p.set("mana", float(data.get("mana", p.get("max_mana"))))
		p.set("estus", int(data.get("estus", 3)))
		p.set("resin", int(data.get("resin", 2)))
		p.set("blade_level", int(data.get("blade_level", 0)))
	# The forge is permanent: the level saved with the run survives death.
	if game.has_method("refresh_shards"):
		game.set("shards", int(data.get("shards", 0)))
		game.call("refresh_shards")
	# Kindling comes before the flask bar: the saved charges sit under the cap
	# the flame had grown to, and an old save without the field is just ×3.
	var kindles := int(data.get("kindles", 0))
	if game.has_method("flask_cap"):
		game.set("estus_shards", int(data.get("estus_shards", 0)))
		game.set("kindles", kindles)
		var cap := int(game.call("flask_cap"))
		p.set("estus_max", cap)
		p.set("estus", mini(int(p.get("estus")), cap))
	if game.has_method("set_hollows"):
		game.call("set_hollows", int(data.get("hollows", 0)))
	if bool(data.get("mimic_dead", false)):
		game.set("mimic_dead", true)
		var m: Node = game.get("mimic")
		if m != null and is_instance_valid(m):
			m.queue_free()
		game.set("mimic", null)
	# The lie stays fallen and the cache stays emptied across a reload.
	if bool(data.get("secret_open", false)):
		game.set("secret_open", true)
		var w: Node = game.get("secret_wall")
		if w != null and is_instance_valid(w) and w.has_method("dissolve"):
			w.call("dissolve")
	if bool(data.get("secret_taken", false)):
		game.set("secret_taken", true)
		var cache: Node = game.get("secret_cache")
		if cache != null and is_instance_valid(cache):
			cache.queue_free()
		game.set("secret_cache", null)
	# A fire seen once stays lit: the warp comes back with the run.
	if bool(data.get("far_fire", false)):
		game.set("far_fire_found", true)
		var far: Node3D = game.get("far_fire")
		if far != null:
			var fl = far.get("flames")
			if fl != null:
				fl.emitting = true
	var rings: Array = []
	var raw_rings = data.get("rings", [])
	if raw_rings is Array:
		rings = raw_rings
	if game.has_method("apply_rings"):
		game.call("apply_rings", rings, str(data.get("ring", "")))
	game.set("souls", int(data.get("souls", 0)))
	game.set("upgrades", int(data.get("upgrades", 0)))
	if game.has_method("refresh_souls"):
		game.refresh_souls()
	var q: Node = game.get("quests")
	var qd: Dictionary = data.get("quest", {})
	if q != null:
		q.set("progress", int(qd.get("progress", 0)))
		q.set("kills", int(qd.get("kills", 0)))
		var done: Array = qd.get("completed", [])
		var m: Dictionary = {}
		for k in done:
			m[str(k)] = true
		q.set("completed", m)
		if q.has_method("refresh"):
			q.refresh()
	return true
