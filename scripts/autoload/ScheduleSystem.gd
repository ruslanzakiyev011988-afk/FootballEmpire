extends Node

var fixtures: Array = []

func generate_season_schedule(game_state: Node) -> void:
	fixtures.clear()
	if game_state == null:
		return

	var clubs_map: Dictionary = game_state.clubs if ("clubs" in game_state and game_state.clubs is Dictionary) else {}
	if clubs_map.size() < 2:
		return

	var by_league: Dictionary = {}
	for c_id in clubs_map.keys():
		var club = clubs_map[c_id]
		if club == null:
			continue
		var cid := _read_str(club, "id", str(c_id))
		var lid := _read_str(club, "league_id", "main_league")
		if lid.strip_edges().is_empty():
			lid = "main_league"
		if not by_league.has(lid):
			by_league[lid] = []
		by_league[lid].append(cid)

	var fixture_idx := 0
	for lid in by_league.keys():
		var team_ids: Array = by_league[lid]
		if team_ids.size() < 2:
			continue
		var league_fixtures := _build_round_robin(team_ids, str(lid), fixture_idx)
		fixture_idx += league_fixtures.size()
		fixtures.append_array(league_fixtures)

	fixtures.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var wa := int(a.get("week", 1))
		var wb := int(b.get("week", 1))
		if wa != wb:
			return wa < wb
		return int(a.get("day", 1)) < int(b.get("day", 1))
	)

func _build_round_robin(team_ids: Array, league_id: String, start_idx: int) -> Array:
	var list: Array = team_ids.duplicate()
	if list.size() % 2 == 1:
		list.append("__BYE__")

	var n := list.size()
	var rounds_per_leg := n - 1
	var half := n / 2
	var result: Array = []
	var idx := start_idx

	for leg in range(2):
		var rot: Array = list.duplicate()
		for r in range(rounds_per_leg):
			var week_num := leg * rounds_per_leg + r + 1
			var match_day := mini(360, week_num * 7 - 2)
			for i in range(half):
				var t1 := str(rot[i])
				var t2 := str(rot[n - 1 - i])
				if t1 == "__BYE__" or t2 == "__BYE__":
					continue
				var home_id := t1 if (leg + r + i) % 2 == 0 else t2
				var away_id := t2 if home_id == t1 else t1
				result.append({
					"id": "fx_%d" % idx,
					"league_id": league_id,
					"week": week_num,
					"day": match_day,
					"home_id": home_id,
					"away_id": away_id,
					"played": false,
					"home_goals": 0,
					"away_goals": 0
				})
				idx += 1

			var last_item = rot.pop_back()
			rot.insert(1, last_item)

	return result

func get_next_fixture_for_club(club_id: String) -> Dictionary:
	for fx in fixtures:
		if not (fx is Dictionary):
			continue
		if bool(fx.get("played", false)):
			continue
		var h := str(fx.get("home_id", ""))
		var a := str(fx.get("away_id", ""))
		if h == club_id or a == club_id:
			return fx
	return {}

func simulate_due_fixtures(game_state: Node, up_to_week: int) -> Array:
	var played_now: Array = []
	if game_state == null:
		return played_now

	var clubs_map: Dictionary = game_state.clubs if ("clubs" in game_state and game_state.clubs is Dictionary) else {}
	var players_map: Dictionary = game_state.players if ("players" in game_state and game_state.players is Dictionary) else {}

	for fx in fixtures:
		if not (fx is Dictionary):
			continue
		if bool(fx.get("played", false)):
			continue
		if int(fx.get("week", 1)) > up_to_week:
			continue

		var hid := str(fx.get("home_id", ""))
		var aid := str(fx.get("away_id", ""))
		if not clubs_map.has(hid) or not clubs_map.has(aid):
			fx["played"] = true
			continue

		var home_club = clubs_map[hid]
		var away_club = clubs_map[aid]
		var res := _simulate_fixture_match(home_club, away_club, players_map)
		var hg := int(res.get("home_goals", 0))
		var ag := int(res.get("away_goals", 0))

		fx["played"] = true
		fx["home_goals"] = hg
		fx["away_goals"] = ag

		_apply_match_stats(home_club, away_club, hg, ag)
		played_now.append(fx)

	return played_now

func _simulate_fixture_match(home_club, away_club, players_map: Dictionary) -> Dictionary:
	var h_ovr := _estimate_club_strength(home_club, players_map) + 3
	var a_ovr := _estimate_club_strength(away_club, players_map)

	var hg := 0
	var ag := 0
	for _m in range(90):
		var h_prob := clampf(0.013 + float(h_ovr - a_ovr) * 0.0005, 0.004, 0.05)
		var a_prob := clampf(0.012 + float(a_ovr - h_ovr) * 0.0005, 0.004, 0.05)
		var roll := randf()
		if roll < h_prob:
			hg += 1
		elif roll < h_prob + a_prob:
			ag += 1

	return {"home_goals": hg, "away_goals": ag}

func _estimate_club_strength(club, players_map: Dictionary) -> int:
	var cid := _read_str(club, "id", "")
	var fallback := _read_int(club, "reputation", 60)
	var sum := 0
	var cnt := 0
	for pid in players_map.keys():
		var p = players_map[pid]
		if p == null:
			continue
		if _read_str(p, "club_id", "") == cid and not _read_bool(p, "retired", false) and not _read_bool(p, "is_academy", false):
			sum += _read_int(p, "overall", fallback)
			cnt += 1
	if cnt == 0:
		return fallback
	return int(round(float(sum) / float(cnt)))

func _apply_match_stats(home_club, away_club, hg: int, ag: int) -> void:
	_add_int(home_club, "played", 1)
	_add_int(home_club, "goals_for", hg)
	_add_int(home_club, "goals_against", ag)

	_add_int(away_club, "played", 1)
	_add_int(away_club, "goals_for", ag)
	_add_int(away_club, "goals_against", hg)

	if hg > ag:
		_add_int(home_club, "won", 1)
		_add_int(home_club, "points", 3)
		_add_int(home_club, "budget", 180000)
		_add_int(away_club, "lost", 1)
		_add_int(away_club, "budget", 40000)
	elif hg < ag:
		_add_int(away_club, "won", 1)
		_add_int(away_club, "points", 3)
		_add_int(away_club, "budget", 180000)
		_add_int(home_club, "lost", 1)
		_add_int(home_club, "budget", 40000)
	else:
		_add_int(home_club, "drawn", 1)
		_add_int(home_club, "points", 1)
		_add_int(home_club, "budget", 95000)
		_add_int(away_club, "drawn", 1)
		_add_int(away_club, "points", 1)
		_add_int(away_club, "budget", 95000)

func _read_str(item, key: String, default_val: String) -> String:
	if item is Dictionary:
		return str(item.get(key, default_val))
	if item is Object:
		for prop in item.get_property_list():
			if str(prop.get("name", "")) == key:
				var v = item.get(key)
				return str(v) if v != null else default_val
	return default_val

func _read_int(item, key: String, default_val: int) -> int:
	if item is Dictionary:
		return int(item.get(key, default_val))
	if item is Object:
		for prop in item.get_property_list():
			if str(prop.get("name", "")) == key:
				var v = item.get(key)
				return int(v) if v != null else default_val
	return default_val

func _read_bool(item, key: String, default_val: bool) -> bool:
	if item is Dictionary:
		return bool(item.get(key, default_val))
	if item is Object:
		for prop in item.get_property_list():
			if str(prop.get("name", "")) == key:
				var v = item.get(key)
				return bool(v) if v != null else default_val
	return default_val

func _add_int(item, key: String, delta: int) -> void:
	var next_v := _read_int(item, key, 0) + delta
	if item is Dictionary:
		item[key] = next_v
	elif item is Object:
		for prop in item.get_property_list():
			if str(prop.get("name", "")) == key:
				item.set(key, next_v)
				return
