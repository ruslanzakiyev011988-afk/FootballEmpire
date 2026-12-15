extends Node

signal state_changed

var mode: String = "club_owner" # "club_owner" или "manager"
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
			var club = Club.from_dict(item) if Club.has_method("from_dict") else item
			var cid := str(club.get("id") if club is Dictionary else club.id)
			if cid.is_empty():
				cid = "club_%d" % clubs.size()
			clubs[cid] = club

	var pl_data := _read_json("res://data/players_seed.json")
	for item in pl_data.get("players", []):
		if item is Dictionary:
			var player = Player.from_dict(item) if Player.has_method("from_dict") else item
			var pid := str(player.get("id") if player is Dictionary else player.id)
			if pid.is_empty():
				pid = "player_%d" % players.size()
			players[pid] = player

	if not clubs.has(active_club_id) and not clubs.is_empty():
		active_club_id = str(clubs.keys()[0])

	emit_signal("state_changed")

func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var text := file.get_as_text()
	var parsed = JSON.parse_string(text)
	return parsed if parsed is Dictionary else {}

func get_active_club():
	if clubs.has(active_club_id):
		return clubs[active_club_id]
	if not clubs.is_empty():
		return clubs[clubs.keys()[0]]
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
		var p_club_id := str(p.get("club_id") if p is Dictionary else p.club_id)
		var is_retired := bool(p.get("retired") if p is Dictionary else p.retired)
		var is_acad := bool(p.get("is_academy") if p is Dictionary else p.is_academy)
		if p_club_id == club_id and not is_retired:
			if include_academy or not is_acad:
				result.append(p)
	result.sort_custom(func(a, b) -> bool:
		var ovr_a := int(a.get("overall") if a is Dictionary else a.overall)
		var ovr_b := int(b.get("overall") if b is Dictionary else b.overall)
		return ovr_a > ovr_b
	)
	return result

func start_new_career(p_mode: String, p_coach_name: String, club_id: String) -> void:
	mode = p_mode
	coach_name = p_coach_name.strip_edges() if not p_coach_name.strip_edges().is_empty() else "Главный тренер"
	if clubs.has(club_id):
		active_club_id = club_id
	current_year = 2026
	current_day = 1
	season_week = 1
	last_match_report.clear()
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
	var club = built["club"]
	var cid := str(club.get("id") if club is Dictionary else club.id)
	clubs[cid] = club
	for p in built["players"]:
		var pid := str(p.get("id") if p is Dictionary else p.id)
		players[pid] = p
	active_club_id = cid
	emit_signal("state_changed")
	return club

func advance_days(days: int = 1) -> void:
	var step_days := maxi(1, days)
	for _i in range(step_days):
		current_day += 1
		if current_day % 7 == 0:
			season_week += 1
			if EconomySim.has_method("process_weekly_finances"):
				EconomySim.process_weekly_finances(self)
		if current_day > 365:
			current_day = 1
			current_year += 1
			if WorldSim.has_method("advance_world_year"):
				WorldSim.advance_world_year(self)
	emit_signal("state_changed")

func play_next_match(detailed: bool = false) -> Dictionary:
	var my_club = get_active_club()
	var opponent = _pick_opponent(my_club)
	var engine := MatchEngine.new()
	engine.setup(my_club, opponent, players)
	var report := engine.simulate_fast() if not detailed else engine.get_snapshot()
	last_match_report = report

	var hg := int(report.get("home_goals", 0))
	var ag := int(report.get("away_goals", 0))
	if my_club is Dictionary:
		my_club["played"] = int(my_club.get("played", 0)) + 1
		my_club["goals_for"] = int(my_club.get("goals_for", 0)) + hg
		my_club["goals_against"] = int(my_club.get("goals_against", 0)) + ag
	else:
		my_club.played += 1
		my_club.goals_for += hg
		my_club.goals_against += ag

	if opponent is Dictionary:
		opponent["played"] = int(opponent.get("played", 0)) + 1
		opponent["goals_for"] = int(opponent.get("goals_for", 0)) + ag
		opponent["goals_against"] = int(opponent.get("goals_against", 0)) + hg
	else:
		opponent.played += 1
		opponent.goals_for += ag
		opponent.goals_against += hg

	if hg > ag:
		if my_club is Dictionary:
			my_club["won"] = int(my_club.get("won", 0)) + 1
			my_club["points"] = int(my_club.get("points", 0)) + 3
		else:
			my_club.won += 1
			my_club.points += 3
		if opponent is Dictionary:
			opponent["lost"] = int(opponent.get("lost", 0)) + 1
		else:
			opponent.lost += 1
	elif hg < ag:
		if opponent is Dictionary:
			opponent["won"] = int(opponent.get("won", 0)) + 1
			opponent["points"] = int(opponent.get("points", 0)) + 3
		else:
			opponent.won += 1
			opponent.points += 3
		if my_club is Dictionary:
			my_club["lost"] = int(my_club.get("lost", 0)) + 1
		else:
			my_club.lost += 1
	else:
		if my_club is Dictionary:
			my_club["drawn"] = int(my_club.get("drawn", 0)) + 1
			my_club["points"] = int(my_club.get("points", 0)) + 1
		else:
			my_club.drawn += 1
			my_club.points += 1
		if opponent is Dictionary:
			opponent["drawn"] = int(opponent.get("drawn", 0)) + 1
			opponent["points"] = int(opponent.get("points", 0)) + 1
		else:
			opponent.drawn += 1
			opponent.points += 1

	advance_days(7)
	emit_signal("state_changed")
	return report

func _pick_opponent(my_club):
	var my_id := str(my_club.get("id") if my_club is Dictionary else my_club.id)
	var my_rep := int(my_club.get("reputation") if my_club is Dictionary else my_club.reputation)
	for c_id in clubs.keys():
		if str(c_id) != my_id:
			return clubs[c_id]
	return {
		"id": "rival_fc",
		"name": "Rival FC",
		"reputation": my_rep
	}
