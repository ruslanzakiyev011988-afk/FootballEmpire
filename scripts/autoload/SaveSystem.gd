extends Node

const SAVE_PATH := "user://save_career.json"

func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)

func save_game(game_state: Node) -> bool:
	if game_state == null:
		return false

	var clubs_arr: Array = []
	var clubs_map: Dictionary = game_state.clubs if ("clubs" in game_state and game_state.clubs is Dictionary) else {}
	for c_id in clubs_map.keys():
		var c = clubs_map[c_id]
		if c != null:
			clubs_arr.append(_item_to_dict(c, str(c_id)))

	var players_arr: Array = []
	var players_map: Dictionary = game_state.players if ("players" in game_state and game_state.players is Dictionary) else {}
	for p_id in players_map.keys():
		var p = players_map[p_id]
		if p != null:
			players_arr.append(_item_to_dict(p, str(p_id)))

	var payload := {
		"mode": str(game_state.mode) if "mode" in game_state else "club_owner",
		"coach_name": str(game_state.coach_name) if "coach_name" in game_state else "Главный тренер",
		"active_club_id": str(game_state.active_club_id) if "active_club_id" in game_state else "real_madrid",
		"current_year": int(game_state.current_year) if "current_year" in game_state else 2026,
		"current_day": int(game_state.current_day) if "current_day" in game_state else 1,
		"season_week": int(game_state.season_week) if "season_week" in game_state else 1,
		"clubs": clubs_arr,
		"players": players_arr
	}

	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(payload, "\t"))
	return true

func load_game(game_state: Node) -> bool:
	if game_state == null or not has_save():
		return false
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return false
	var parsed = JSON.parse_string(file.get_as_text())
	if not (parsed is Dictionary):
		return false

	if "mode" in game_state:
		game_state.mode = str(parsed.get("mode", "club_owner"))
	if "coach_name" in game_state:
		game_state.coach_name = str(parsed.get("coach_name", "Главный тренер"))
	if "active_club_id" in game_state:
		game_state.active_club_id = str(parsed.get("active_club_id", "real_madrid"))
	if "current_year" in game_state:
		game_state.current_year = int(parsed.get("current_year", 2026))
	if "current_day" in game_state:
		game_state.current_day = int(parsed.get("current_day", 1))
	if "season_week" in game_state:
		game_state.season_week = int(parsed.get("season_week", 1))

	if "clubs" in game_state and game_state.clubs is Dictionary:
		game_state.clubs.clear()
		for c_data in parsed.get("clubs", []):
			if c_data is Dictionary:
				var club = _dict_to_club(c_data)
				var c_id := _read_str(club, "id", str(c_data.get("id", "")))
				if not c_id.is_empty():
					game_state.clubs[c_id] = club

	if "players" in game_state and game_state.players is Dictionary:
		game_state.players.clear()
		for p_data in parsed.get("players", []):
			if p_data is Dictionary:
				var player = _dict_to_player(p_data)
				var p_id := _read_str(player, "id", str(p_data.get("id", "")))
				if not p_id.is_empty():
					game_state.players[p_id] = player

	if "clubs" in game_state and "active_club_id" in game_state:
		if not game_state.clubs.has(game_state.active_club_id) and not game_state.clubs.is_empty():
			game_state.active_club_id = str(game_state.clubs.keys()[0])

	if game_state.has_signal("state_changed"):
		game_state.emit_signal("state_changed")
	return true

func _item_to_dict(item, fallback_id: String) -> Dictionary:
	if item is Dictionary:
		var copy := item.duplicate(true)
		if not copy.has("id") or str(copy["id"]).is_empty():
			copy["id"] = fallback_id
		return copy
	if item is Object and item.has_method("to_dict"):
		var d = item.to_dict()
		if d is Dictionary:
			return d
	var out := {"id": fallback_id}
	if item is Object:
		for prop in item.get_property_list():
			var prop_name := str(prop.get("name", ""))
			var usage := int(prop.get("usage", 0))
			if (usage & PROPERTY_USAGE_SCRIPT_VARIABLE) != 0 and not prop_name.is_empty():
				out[prop_name] = item.get(prop_name)
	return out

func _dict_to_club(data: Dictionary):
	if ClassDB.class_exists("Club"):
		var c = ClassDB.instantiate("Club")
		if c != null and c.has_method("from_dict"):
			var res = c.from_dict(data)
			return res if res != null else c
		if c != null:
			for k in data.keys():
				_set_prop_safe(c, str(k), data[k])
			return c
	return data.duplicate(true)

func _dict_to_player(data: Dictionary):
	if ClassDB.class_exists("Player"):
		var p = ClassDB.instantiate("Player")
		if p != null and p.has_method("from_dict"):
			var res = p.from_dict(data)
			return res if res != null else p
		if p != null:
			for k in data.keys():
				_set_prop_safe(p, str(k), data[k])
			return p
	return data.duplicate(true)

func _read_str(item, key: String, default_val: String) -> String:
	if item is Dictionary:
		return str(item.get(key, default_val))
	if item is Object:
		for prop in item.get_property_list():
			if str(prop.get("name", "")) == key:
				var v = item.get(key)
				return str(v) if v != null else default_val
	return default_val

func _set_prop_safe(obj: Object, prop_name: String, value) -> void:
	for prop in obj.get_property_list():
		if str(prop.get("name", "")) == prop_name:
			obj.set(prop_name, value)
			return
