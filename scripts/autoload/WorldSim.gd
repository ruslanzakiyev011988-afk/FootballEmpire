extends Node

static func advance_world_year(game_state: Node) -> void:
	if game_state == null:
		return

	var players_map: Dictionary = game_state.players if ("players" in game_state and game_state.players is Dictionary) else {}
	var clubs_map: Dictionary = game_state.clubs if ("clubs" in game_state and game_state.clubs is Dictionary) else {}

	for p_id in players_map.keys():
		var p = players_map[p_id]
		if p == null:
			continue
		if p is Object and p.has_method("advance_year"):
			p.advance_year()
		else:
			var cur_age := _read_int(p, "age", 20)
			_write_int_safe(p, "age", cur_age + 1)

	for c_id in clubs_map.keys():
		var club = clubs_map[c_id]
		if club == null:
			continue
		var club_id := _read_str(club, "id", str(c_id))
		_promote_ready_youth(club, players_map, club_id)
		_maybe_generate_youth_prospect(club, players_map, club_id)

	var country_ids: Array = []
	if "countries" in game_state and game_state.countries is Array:
		for c_dict in game_state.countries:
			if c_dict is Dictionary:
				country_ids.append(str(c_dict.get("id", "ESP")))
			elif c_dict != null:
				country_ids.append(_read_str(c_dict, "id", "ESP"))

	var cur_year := int(game_state.current_year) if "current_year" in game_state else 2026
	if cur_year % 4 == 0 and country_ids.size() >= 2:
		if ClassDB.class_exists("NationsAndWorldCup") and ClassDB.can_instantiate("NationsAndWorldCup"):
			var cup = ClassDB.instantiate("NationsAndWorldCup")
			if cup != null and cup.has_method("simulate_tournament"):
				cup.simulate_tournament(country_ids, players_map, "World Cup %d" % cur_year)

static func _promote_ready_youth(club, all_players: Dictionary, club_id: String) -> void:
	for p_id in all_players.keys():
		var p = all_players[p_id]
		if p == null:
			continue
		if _read_str(p, "club_id", "") == club_id and _read_bool(p, "is_academy", false) and _read_int(p, "age", 0) >= 17 and not _read_bool(p, "retired", false):
			_write_bool_safe(p, "is_academy", false)

static func _maybe_generate_youth_prospect(club, all_players: Dictionary, club_id: String) -> void:
	var acad_level := _read_int(club, "academy_level", 1)
	if randf() > clampf(0.25 + float(acad_level) * 0.12, 0.25, 0.90):
		return

	var first_names := ["Leo", "Thiago", "Enzo", "Milan", "Arda", "Rafael", "Luka", "Samir", "Jonas", "Noel"]
	var last_names := ["Mendez", "Costa", "Vance", "Kovac", "Aliyev", "Weber", "Sato", "Ramos", "Lind", "Moretti"]
	var positions := ["ST", "LW", "RW", "CM", "CDM", "CB", "LB", "RB", "GK"]

	var p_id := "youth_%s_%d_%d" % [club_id, randi() % 9999, randi() % 999]
	var full_name := "%s %s" % [first_names[randi() % first_names.size()], last_names[randi() % last_names.size()]]
	var age := randi_range(12, 16)
	var nationality := _read_str(club, "country_id", "ESP")
	var pos := str(positions[randi() % positions.size()])
	var ovr := clampi(38 + acad_level * 3 + randi_range(-4, 5), 35, 68)
	var pot := clampi(ovr + acad_level * 4 + randi_range(4, 18), ovr, 96)
	var talent := clampf(randf_range(0.2, 0.95), 0.1, 1.0)
	var wage := 500 if age < 16 else 2500
	var market_val := maxi(50000, pot * pot * 1500)
	var attrs := {
		"pace": clampi(ovr + randi_range(-5, 8), 30, 90),
		"finishing": clampi(ovr + randi_range(-8, 6), 25, 90),
		"passing": clampi(ovr + randi_range(-5, 7), 30, 90),
		"defending": clampi(ovr + randi_range(-8, 6), 25, 90),
		"stamina": clampi(ovr + randi_range(-4, 7), 35, 90)
	}

	if ClassDB.class_exists("Player"):
		var p = ClassDB.instantiate("Player")
		if p != null:
			_write_str_safe(p, "id", p_id)
			_write_str_safe(p, "full_name", full_name)
			_write_int_safe(p, "age", age)
			_write_str_safe(p, "nationality", nationality)
			_write_str_safe(p, "club_id", club_id)
			_write_str_safe(p, "position", pos)
			_write_int_safe(p, "overall", ovr)
			_write_int_safe(p, "potential", pot)
			_write_float_safe(p, "talent_factor", talent)
			_write_int_safe(p, "morale", 80)
			_write_int_safe(p, "form", 75)
			_write_int_safe(p, "wage", wage)
			_write_int_safe(p, "market_value", market_val)
			_write_bool_safe(p, "is_academy", true)
			_write_bool_safe(p, "retired", false)
			_write_dict_safe(p, "attributes", attrs)
			all_players[p_id] = p
			return

	all_players[p_id] = {
		"id": p_id,
		"full_name": full_name,
		"age": age,
		"nationality": nationality,
		"club_id": club_id,
		"position": pos,
		"overall": ovr,
		"potential": pot,
		"talent_factor": talent,
		"morale": 80,
		"form": 75,
		"wage": wage,
		"market_value": market_val,
		"is_academy": true,
		"retired": false,
		"attributes": attrs
	}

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

static func _write_float_safe(item, key: String, value: float) -> void:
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

static func _write_bool_safe(item, key: String, value: bool) -> void:

