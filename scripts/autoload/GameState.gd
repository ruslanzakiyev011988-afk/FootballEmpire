extends Node

signal state_changed

var mode: String = "club_owner"
var coach_name: String = "Главный тренер"
var active_club_id: String = "real_madrid"
var current_year: int = 2026
var current_day: int = 1
var season_week: int = 1

var countries: Array = []
var leagues: Array = []
var clubs: Dictionary = {}
var players: Dictionary = {}
var last_match_report: Dictionary = {}

func _ready() -> void:
	load_seed_data()

func load_seed_data() -> void:
	countries.clear()
	leagues.clear()
	clubs.clear()
	players.clear()

	var c_data := _read_json("res://data/countries.json")
	for item in c_data.get("countries", []):
		countries.append(item)

	var l_data := _read_json("res://data/leagues.json")
	for item in l_data.get("leagues", []):
		leagues.append(item)

	var cl_data := _read_json("res://data/clubs_seed.json")
	for item in cl_data.get("clubs", []):
		if item is Dictionary:
			var club := item.duplicate(true)
			var cid := str(club.get("id", ""))
			if cid.strip_edges().is_empty():
				cid = "club_%d" % clubs.size()
			club["id"] = cid
			_ensure_club_defaults(club)
			clubs[cid] = club

	# Если файл клубов пуст или не загрузился — поднимаем резервный пул клубов, чтобы мир не был пустым
	if clubs.size() < 2:
		_load_fallback_clubs()

	var pl_data := _read_json("res://data/players_seed.json")
	for item in pl_data.get("players", []):
		if item is Dictionary:
			var player := item.duplicate(true)
			var pid := str(player.get("id", ""))
			if pid.strip_edges().is_empty():
				pid = "player_%d" % players.size()
			player["id"] = pid
			players[pid] = player

	if players.is_empty():
		_load_fallback_players()

	if not clubs.has(active_club_id) and not clubs.is_empty():
		active_club_id = str(clubs.keys()[0])

	_rebuild_schedule()
	emit_signal("state_changed")

func _ensure_club_defaults(club: Dictionary) -> void:
	if not club.has("name") or str(club.get("name", "")).strip_edges().is_empty():
		club["name"] = str(club.get("id", "Клуб"))
	if not club.has("budget"):
		club["budget"] = 15000000
	if not club.has("reputation"):
		club["reputation"] = 70
	if not club.has("points"):
		club["points"] = 0
	if not club.has("won"):
		club["won"] = 0
	if not club.has("drawn"):
		club["drawn"] = 0
	if not club.has("lost"):
		club["lost"] = 0
	if not club.has("played"):
		club["played"] = 0
	if not club.has("goals_for"):
		club["goals_for"] = 0
	if not club.has("goals_against"):
		club["goals_against"] = 0
	if not club.has("academy_level"):
		club["academy_level"] = 1
	if not club.has("training_level"):
		club["training_level"] = 1
	if not club.has("stadium_capacity"):
		club["stadium_capacity"] = 25000

func _load_fallback_clubs() -> void:
	var fallback := [
		{"id": "real_madrid", "name": "Реал Мадрид", "league_id": "la_liga", "budget": 45000000, "reputation": 92},
		{"id": "barcelona", "name": "Барселона", "league_id": "la_liga", "budget": 38000000, "reputation": 90},
		{"id": "atletico_madrid", "name": "Атлетико", "league_id": "la_liga", "budget": 25000000, "reputation": 84},
		{"id": "man_city", "name": "Манчестер Сити", "league_id": "epl", "budget": 50000000, "reputation": 93},
		{"id": "arsenal", "name": "Арсенал", "league_id": "epl", "budget": 35000000, "reputation": 86},
		{"id": "liverpool", "name": "Ливерпуль", "league_id": "epl", "budget": 36000000, "reputation": 87},
		{"id": "inter", "name": "Интер", "league_id": "serie_a", "budget": 28000000, "reputation": 85},
		{"id": "qarabag", "name": "Карабах", "league_id": "prem_liqa", "budget": 12000000, "reputation": 74}
	]
	for item in fallback:
		var c: Dictionary = item.duplicate(true)
		_ensure_club_defaults(c)
		clubs[str(c["id"])] = c

func _load_fallback_players() -> void:
	var pos_list := ["GK", "CB", "LB", "RB", "CDM", "CM", "LW", "RW", "ST"]
	var idx := 0
	for cid in clubs.keys():
		var rep := int(clubs[cid].get("reputation", 70))
		for p_i in range(11):
			var pid := "p_%s_%d" % [str(cid), idx]
			idx += 1
			var ovr := clampi(rep + randi_range(-6, 5), 55, 92)
			players[pid] = {
				"id": pid,
				"full_name": "Игрок %d" % idx,
				"age": randi_range(18, 32),
				"position": pos_list[p_i % pos_list.size()],
				"overall": ovr,
				"potential": clampi(ovr + randi_range(0, 6), ovr, 95),
				"wage": ovr * 1500,
				"club_id": str(cid),
				"is_academy": false,
				"retired": false
			}

func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var parsed = JSON.parse_string(file.get_as_text())
	return parsed if parsed is Dictionary else {}

func get_active_club():
	if clubs.has(active_club_id) and clubs[active_club_id] != null:
		return clubs[active_club_id]
	for k in clubs.keys():
		if clubs[k] != null:
			return clubs[k]
	return {
		"id": "default_club",
		"name": "Стартовый клуб",
		"budget": 15000000,
		"points": 0,
		"won": 0,
		"drawn": 0,
		"lost": 0,
		"played": 0,
		"goals_for": 0,
		"goals_against": 0,
		"reputation": 70
	}

func get_club_players(club_id: String, include_academy: bool = true) -> Array:
	var result: Array = []
	for p_id in players.keys():
		var p = players[p_id]
		if p == null:
			continue
		var p_club_id := _read_str(p, "club_id", "")
		var is_retired := _read_bool(p, "retired", false)
		var is_acad := _read_bool(p, "is_academy", false)
		if p_club_id == club_id and not is_retired:
			if include_academy or not is_acad:
				result.append(p)
	result.sort_custom(func(a, b) -> bool:
		return _read_int(a, "overall", 50) > _read_int(b, "overall", 50)
	)
	return result

func start_new_career(p_mode: String, p_coach_name: String, club_id: String) -> void:
	mode = p_mode if not p_mode.strip_edges().is_empty() else "club_owner"
	coach_name = p_coach_name.strip_edges() if not p_coach_name.strip_edges().is_empty() else "Главный тренер"
	if clubs.has(club_id):
		active_club_id = club_id
	current_year = 2026
	current_day = 1
	season_week = 1
	last_match_report.clear()
	_rebuild_schedule()
	emit_signal("state_changed")

func create_and_select_custom_club(
	club_name: String,
	country_id: String,
	league_id: String,
	city: String,
	stadium_name: String,
	budget: int,
	reputation: int,
	equity_percent: float
):
	var club := {
		"id": "custom_club_%d" % (randi() % 9000 + 1000),
		"name": club_name.strip_edges() if not club_name.strip_edges().is_empty() else "Empire United",
		"country_id": country_id,
		"league_id": league_id if not league_id.strip_edges().is_empty() else "main_league",
		"city": city,
		"stadium_name": stadium_name,
		"budget": maxi(5000000, budget),
		"reputation": clampi(reputation, 45, 95),
		"equity_percent": equity_percent,
		"points": 0,
		"won": 0,
		"drawn": 0,
		"lost": 0,
		"played": 0,
		"goals_for": 0,
		"goals_against": 0,
		"academy_level": 1,
		"training_level": 1,
		"stadium_capacity": 25000
	}
	var cid := str(club["id"])
	clubs[cid] = club
	active_club_id = cid
	_rebuild_schedule()
	emit_signal("state_changed")
	return club

func advance_days(days: int = 1) -> void:
	var step_days := maxi(1, days)
	for _i in range(step_days):
		current_day += 1
		if current_day % 7 == 0:
			season_week += 1
			if has_node("/root/EconomySim") and EconomySim.has_method("process_weekly_finances"):
				EconomySim.process_weekly_finances(self)
			_run_due_matches()
		if current_day > 365:
			current_day = 1
			current_year += 1
			if has_node("/root/WorldSim") and WorldSim.has_method("advance_world_year"):
				WorldSim.advance_world_year(self)
			_rebuild_schedule()
	emit_signal("state_changed")

func _rebuild_schedule() -> void:
	if has_node("/root/ScheduleSystem") and ScheduleSystem.has_method("generate_season_schedule"):
		ScheduleSystem.generate_season_schedule(self)

func _run_due_matches() -> void:
	if not has_node("/root/ScheduleSystem") or not ScheduleSystem.has_method("simulate_due_fixtures"):
		return
	var played_list: Array = ScheduleSystem.simulate_due_fixtures(self, season_week)
	for fx in played_list:
		if fx is Dictionary:
			var hid := str(fx.get("home_id", ""))
			var aid := str(fx.get("away_id", ""))
			if hid == active_club_id or aid == active_club_id:
				last_match_report = fx

func play_next_match(detailed: bool = false) -> Dictionary:
	var my_club = get_active_club()
	var opponent = _pick_opponent(my_club)
	var my_id := _read_str(my_club, "id", "")
	var opp_id := _read_str(opponent, "id", "rival_fc")

	var my_ovr := _get_team_ovr(my_id, _read_int(my_club, "reputation", 70))
	var opp_ovr := _get_team_ovr(opp_id, _read_int(opponent, "reputation", 70))
	var hg := 0
	var ag := 0
	for _m in range(90):
		var h_prob := clampf(0.014 + float(my_ovr - opp_ovr) * 0.0005, 0.004, 0.055)
		var a_prob := clampf(0.012 + float(opp_ovr - my_ovr) * 0.0005, 0.004, 0.050)
		var roll := randf()
		if roll < h_prob:
			hg += 1
		elif roll < h_prob + a_prob:
			ag += 1

	var report := {
		"home_id": my_id,
		"away_id": opp_id,
		"opponent": _read_str(opponent, "name", "Соперник"),
		"home_goals": hg,
		"away_goals": ag,
		"detailed": detailed
	}
	last_match_report = report

	_add_int_safe(my_club, "played", 1)
	_add_int_safe(my_club, "goals_for", hg)
	_add_int_safe(my_club, "goals_against", ag)

	_add_int_safe(opponent, "played", 1)
	_add_int_safe(opponent, "goals_for", ag)
	_add_int_safe(opponent, "goals_against", hg)

	if hg > ag:
		_add_int_safe(my_club, "won", 1)
		_add_int_safe(my_club, "points", 3)
		_add_int_safe(my_club, "budget", 250000)
		_add_int_safe(opponent, "lost", 1)
	elif hg < ag:
		_add_int_safe(opponent, "won", 1)
		_add_int_safe(opponent, "points", 3)
		_add_int_safe(my_club, "lost", 1)
		_add_int_safe(my_club, "budget", 60000)
	else:
		_add_int_safe(my_club, "drawn", 1)
		_add_int_safe(my_club, "points", 1)
		_add_int_safe(opponent, "drawn", 1)
		_add_int_safe(opponent, "points", 1)
		_add_int_safe(my_club, "budget", 120000)

	advance_days(7)
	emit_signal("state_changed")
	return report

func _get_team_ovr(club_id: String, fallback: int) -> int:
	var roster := get_club_players(club_id, false)
	if roster.is_empty():
		return fallback
	var total := 0
	for p in roster:
		total += _read_int(p, "overall", fallback)
	return int(round(float(total) / float(roster.size())))

func _pick_opponent(my_club):
	var my_id := _read_str(my_club, "id", "")
	if has_node("/root/ScheduleSystem") and ScheduleSystem.has_method("get_next_fixture_for_club"):
		var fx: Dictionary = ScheduleSystem.get_next_fixture_for_club(my_id)
		if not fx.is_empty():
			var hid := str(fx.get("home_id", ""))
			var aid := str(fx.get("away_id", ""))
			var opp_id := aid if hid == my_id else hid
			if clubs.has(opp_id) and clubs[opp_id] != null:
				return clubs[opp_id]

	var my_rep := _read_int(my_club, "reputation", 70)
	for c_id in clubs.keys():
		if str(c_id) != my_id and clubs[c_id] != null:
			return clubs[c_id]
	return {
		"id": "rival_fc",
		"name": "Rival FC",
		"reputation": my_rep
	}

func _read_raw(item, key: String, default_val):
	if item is Dictionary:
		return item.get(key, default_val)
	if item is Object:
		for prop in item.get_property_list():
			if str(prop.get("name", "")) == key:
				return item.get(key)
	return default_val

func _read_str(item, key: String, default_val: String) -> String:
	var v = _read_raw(item, key, default_val)
	return str(v) if v != null else default_val

func _read_int(item, key: String, default_val: int) -> int:
	var v = _read_raw(item, key, default_val)
	return int(v) if v != null else default_val

func _read_bool(item, key: String, default_val: bool) -> bool:
	var v = _read_raw(item, key, default_val)
	return bool(v) if v != null else default_val

func _add_int_safe(item, key: String, delta: int) -> void:
	var next_val := _read_int(item, key, 0) + delta
	if item is Dictionary:
		item[key] = next_val
	elif item is Object:
		for prop in item.get_property_list():
			if str(prop.get("name", "")) == key:
				item.set(key, next_val)
				return
