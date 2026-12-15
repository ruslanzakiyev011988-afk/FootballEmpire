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
			var club = _dict_to_club(item)
			var cid := _read_str(club, "id", str(item.get("id", "")))
			if cid.is_empty():
				cid = "club_%d" % clubs.size()
			_write_str_safe(club, "id", cid)
			clubs[cid] = club

	var pl_data := _read_json("res://data/players_seed.json")
	for item in pl_data.get("players", []):
		if item is Dictionary:
			var player = _dict_to_player(item)
			var pid := _read_str(player, "id", str(item.get("id", "")))
			if pid.is_empty():
				pid = "player_%d" % players.size()
			_write_str_safe(player, "id", pid)
			players[pid] = player

	if not clubs.has(active_club_id) and not clubs.is_empty():
		active_club_id = str(clubs.keys()[0])

	_rebuild_schedule()
	emit_signal("state_changed")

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
		"budget": 1000000,
		"points": 0,
		"won": 0,
		"drawn": 0,
		"lost": 0,
		"played": 0,
		"goals_for": 0,
		"goals_against": 0,
		"reputation": 50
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
	var built := ClubCreator.create_custom_club(
		club_name, country_id, league_id, city, stadium_name, budget, reputation, equity_percent
	)
	var club = built.get("club", null)
	if club == null:
		club = {
			"id": "custom_club_%d" % (randi() % 9000 + 1000),
			"name": club_name if not club_name.strip_edges().is_empty() else "Empire United",
			"budget": maxi(500000, budget),
			"reputation": clampi(reputation, 35, 95),
			"points": 0, "won": 0, "drawn": 0, "lost": 0, "played": 0, "goals_for": 0, "goals_against": 0
		}
	var cid := _read_str(club, "id", "custom_club")
	_write_str_safe(club, "id", cid)
	clubs[cid] = club

	var built_players = built.get("players", [])
	if built_players is Array:
		for p in built_players:
			if p == null:
				continue
			var pid := _read_str(p, "id", "p_%d" % players.size())
			_write_str_safe(p, "id", pid)
			_write_str_safe(p, "club_id", cid)
			players[pid] = p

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
			EconomySim.process_weekly_finances(self)
			_run_due_matches()
		if current_day > 365:
			current_day = 1
			current_year += 1
			WorldSim.advance_world_year(self)
			_rebuild_schedule()
	emit_signal("state_changed")

func _rebuild_schedule() -> void:
	if has_node("/root/ScheduleSystem"):
		get_node("/root/ScheduleSystem").generate_season_schedule(self)

func _run_due_matches() -> void:
	if not has_node("/root/ScheduleSystem"):
		return
	var sched := get_node("/root/ScheduleSystem")
	var played_list: Array = sched.simulate_due_fixtures(self, season_week)
	for fx in played_list:
		if fx is Dictionary:
			var hid := str(fx.get("home_id", ""))
			var aid := str(fx.get("away_id", ""))
			if hid == active_club_id or aid == active_club_id:
				last_match_report = fx

func play_next_match(detailed: bool = false) -> Dictionary:
	var my_club = get_active_club()
	var opponent = _pick_opponent(my_club)
	var engine := MatchEngine.new()
	engine.setup(my_club, opponent, players)
	var report := engine.simulate_fast() if not detailed else engine.get_snapshot()
	last_match_report = report

	var hg := int(report.get("home_goals", 0))
	var ag := int(report.get("away_goals", 0))

	_add_int_safe(my_club, "played", 1)
	_add_int_safe(my_club, "goals_for", hg)
	_add_int_safe(my_club, "goals_against", ag)

	_add_int_safe(opponent, "played", 1)
	_add_int_safe(opponent, "goals_for", ag)
	_add_int_safe(opponent, "goals_against", hg)

	if hg > ag:
		_add_int_safe(my_club, "won", 1)
		_add_int_safe(my_club, "points", 3)
		_add_int_safe(opponent, "lost", 1)
	elif hg < ag:
		_add_int_safe(opponent, "won", 1)
		_add_int_safe(opponent, "points", 3)
		_add_int_safe(my_club, "lost", 1)
	else:
		_add_int_safe(my_club, "drawn", 1)
		_add_int_safe(my_club, "points", 1)
		_add_int_safe(opponent, "drawn", 1)
		_add_int_safe(opponent, "points", 1)

	advance_days(7)
	emit_signal("state_changed")
	return report

func _pick_opponent(my_club):
	var my_id := _read_str(my_club, "id", "")
	if has_node("/root/ScheduleSystem"):
		var fx: Dictionary = get_node("/root/ScheduleSystem").get_next_fixture_for_club(my_id)
		if not fx.is_empty():
			var hid := str(fx.get("home_id", ""))
			var aid := str(fx.get("away_id", ""))
			var opp_id := aid if hid == my_id else hid
			if clubs.has(opp_id) and clubs[opp_id] != null:
				return clubs[opp_id]

	var my_rep := _read_int(my_club, "reputation", 60)
	for c_id in clubs.keys():
		if str(c_id) != my_id and clubs[c_id] != null:
			return clubs[c_id]
	return {
		"id": "rival_fc",
		"name": "Rival FC",
		"reputation": my_rep
	}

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

func _write_str_safe(item, key: String, value: String) -> void:
	if item is Dictionary:
		item[key] = value
	elif item is Object:
		for prop in item.get_property_list():
			if str(prop.get("name", "")) == key:
				item.set(key, value)
				return

func _add_int_safe(item, key: String, delta: int) -> void:
	var cur := _read_int(item, key, 0)
	var next_val := cur + delta
	if item is Dictionary:
		item[key] = next_val
	elif item is Object:
		for prop in item.get_property_list():
			if str(prop.get("name", "")) == key:
				item.set(key, next_val)
				return

func _set_prop_safe(obj: Object, prop_name: String, value) -> void:
	for prop in obj.get_property_list():
		if str(prop.get("name", "")) == prop_name:
			obj.set(prop_name, value)
			return
