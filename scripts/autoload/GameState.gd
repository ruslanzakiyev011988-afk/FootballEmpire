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
		var club := Club.from_dict(item)
		clubs[club.id] = club

	var pl_data := _read_json("res://data/players_seed.json")
	for item in pl_data.get("players", []):
		var player := Player.from_dict(item)
		players[player.id] = player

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

func get_active_club() -> Club:
	if clubs.has(active_club_id):
		return clubs[active_club_id]
	if not clubs.is_empty():
		return clubs[clubs.keys()[0]]
	return Club.new()

func get_club_players(club_id: String, include_academy: bool = true) -> Array:
	var result: Array = []
	for p_id in players.keys():
		var p: Player = players[p_id]
		if p.club_id == club_id and not p.retired:
			if include_academy or not p.is_academy:
				result.append(p)
	result.sort_custom(func(a: Player, b: Player) -> bool: return a.overall > b.overall)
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
) -> Club:
	var built := ClubCreator.create_custom_club(
		club_name, country_id, league_id, city, stadium_name, budget, reputation, equity_percent
	)
	var club: Club = built["club"]
	clubs[club.id] = club
	for p in built["players"]:
		players[p.id] = p
	active_club_id = club.id
	emit_signal("state_changed")
	return club

func advance_days(days: int = 1) -> void:
	var step_days := maxi(1, days)
	for _i in range(step_days):
		current_day += 1
		if current_day % 7 == 0:
			season_week += 1
			EconomySim.process_weekly_finances(self)
		if current_day > 365:
			current_day = 1
			current_year += 1
			WorldSim.advance_world_year(self)
	emit_signal("state_changed")

func play_next_match(detailed: bool = false) -> Dictionary:
	var my_club := get_active_club()
	var opponent := _pick_opponent(my_club)
	var engine := MatchEngine.new()
	engine.setup(my_club, opponent, players)
	var report := engine.simulate_fast() if not detailed else engine.get_snapshot()
	last_match_report = report

	my_club.played += 1
	opponent.played += 1
	my_club.goals_for += int(report.get("home_goals", 0))
	my_club.goals_against += int(report.get("away_goals", 0))
	opponent.goals_for += int(report.get("away_goals", 0))
	opponent.goals_against += int(report.get("home_goals", 0))

	var hg := int(report.get("home_goals", 0))
	var ag := int(report.get("away_goals", 0))
	if hg > ag:
		my_club.won += 1
		my_club.points += 3
		opponent.lost += 1
	elif hg < ag:
		opponent.won += 1
		opponent.points += 3
		my_club.lost += 1
	else:
		my_club.drawn += 1
		opponent.drawn += 1
		my_club.points += 1
		opponent.points += 1

	advance_days(7)
	emit_signal("state_changed")
	return report

func _pick_opponent(my_club: Club) -> Club:
	for c_id in clubs.keys():
		if c_id != my_club.id:
			return clubs[c_id]
	var fallback := Club.new()
	fallback.id = "rival_fc"
	fallback.name = "Rival FC"
	fallback.reputation = my_club.reputation
	return fallback
