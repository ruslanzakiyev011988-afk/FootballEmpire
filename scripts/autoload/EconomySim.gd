extends Node

static func process_weekly_finances(game_state: Node) -> void:
	if game_state == null:
		return
	var clubs_map: Dictionary = game_state.clubs if ("clubs" in game_state and game_state.clubs is Dictionary) else {}
	var players_map: Dictionary = game_state.players if ("players" in game_state and game_state.players is Dictionary) else {}

	for c_id in clubs_map.keys():
		var club = clubs_map[c_id]
		if club == null:
			continue

		var club_id := _read_str(club, "id", str(c_id))
		var weekly_wage := 0

		for p_id in players_map.keys():
			var p = players_map[p_id]
			if p == null:
				continue
			if _read_str(p, "club_id", "") == club_id and not _read_bool(p, "retired", false):
				weekly_wage += _read_int(p, "wage", 0)

		var cap := float(_read_int(club, "stadium_capacity", 10000))
		var rep := _read_int(club, "reputation", 50)
		var acad := _read_int(club, "academy_level", 1)
		var train := _read_int(club, "training_level", 1)

		var stadium_income := int(round(cap * (float(rep) / 100.0) * 14.0))
		var sponsor_income := rep * 18000
		var facility_upkeep := (acad + train) * 45000

		var net_change := stadium_income + sponsor_income - weekly_wage - facility_upkeep
		var current_budget := _read_int(club, "budget", 0)
		_write_int_safe(club, "budget", current_budget + net_change)

		_process_transfer_list(club, players_map, club_id)

static func _process_transfer_list(club, all_players: Dictionary, club_id: String) -> void:
	var listed_raw = _read_raw(club, "transfer_listed_player_ids", null)
	if not (listed_raw is Array) or listed_raw.is_empty():
		return

	var remaining: Array = []
	for p_id in listed_raw:
		var id_str := str(p_id)
		if not all_players.has(id_str):
			continue
		var p = all_players[id_str]
		if p == null:
			continue
		if _read_str(p, "club_id", "") != club_id or _read_bool(p, "retired", false):
			continue

		# Небольшой еженедельный шанс получить предложение на игрока из трансфер-листа
		if randf() < 0.14:
			var m_val := _read_int(p, "market_value", 250000)
			var fee := maxi(100000, int(round(float(m_val) * randf_range(0.85, 1.15))))
			var cur_budget := _read_int(club, "budget", 0)
			_write_int_safe(club, "budget", cur_budget + fee)
			_write_str_safe(p, "club_id", "free_agents")
			var cur_morale := _read_int(p, "morale", 75)
			_write_int_safe(p, "morale", clampi(cur_morale + 5, 1, 100))
		else:
			remaining.append(id_str)

	_write_array_safe(club, "transfer_listed_player_ids", remaining)

static func _read_raw(item, key: String, default_val):
	if item is Dictionary:
		return item.get(key, default_val)
	if item is Object:
		for prop in item.get_property_list():
			if str(prop.get("name", "")) == key:
				return item.get(key)
	return default_val

static func _read_str(item, key: String, default_val: String) -> String:
	var v = _read_raw(item, key, default_val)
	return str(v) if v != null else default_val

static func _read_int(item, key: String, default_val: int) -> int:
	var v = _read_raw(item, key, default_val)
	return int(v) if v != null else default_val

static func _read_bool(item, key: String, default_val: bool) -> bool:
	var v = _read_raw(item, key, default_val)
	return bool(v) if v != null else default_val

static func _write_int_safe(item, key: String, value: int) -> void:
	if item is Dictionary:
		item[key] = value
	elif item is Object:
		for prop in item.get_property_list():
			if str(prop.get("name", "")) == key:
				item.set(key, value)
				return

static func _write_str_safe(item, key: String, value: String) -> void:
	if item is Dictionary:
		item[key] = value
	elif item is Object:
		for prop in item.get_property_list():
			if str(prop.get("name", "")) == key:
				item.set(key, value)
				return

static func _write_array_safe(item, key: String, value: Array) -> void:
	if item is Dictionary:
		item[key] = value
	elif item is Object:
		for prop in item.get_property_list():
			if str(prop.get("name", "")) == key:
				item.set(key, value)
				return
