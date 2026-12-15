class_name MatchEngine
extends RefCounted

const TACTIC_MODIFIERS := {
	"balanced": {"attack": 1.00, "defense": 1.00, "stamina_drain": 1.00},
	"counter_attack": {"attack": 1.08, "defense": 1.03, "stamina_drain": 1.04},
	"possession": {"attack": 1.05, "defense": 1.04, "stamina_drain": 0.96},
	"pressing": {"attack": 1.12, "defense": 0.97, "stamina_drain": 1.18},
	"defensive": {"attack": 0.88, "defense": 1.14, "stamina_drain": 0.92}
}

var home_club: Club
var away_club: Club
var home_players: Array = []
var away_players: Array = []
var minute: int = 0
var home_goals: int = 0
var away_goals: int = 0
var home_shots: int = 0
var away_shots: int = 0
var home_possession: int = 50
var offside_trap_home: bool = false
var offside_trap_away: bool = false
var captain_id_home: String = ""
var captain_id_away: String = ""
var events: Array = []
var finished: bool = false

func setup(p_home: Club, p_away: Club, all_players: Dictionary) -> void:
	home_club = p_home
	away_club = p_away
	home_players = _collect_match_squad(home_club.id, all_players)
	away_players = _collect_match_squad(away_club.id, all_players)
	minute = 0
	home_goals = 0
	away_goals = 0
	home_shots = 0
	away_shots = 0
	finished = false
	events.clear()

	if not home_players.is_empty():
		captain_id_home = home_players[0].id
	if not away_players.is_empty():
		captain_id_away = away_players[0].id

	var h_poss := 54 if home_club.tactic == "possession" else 48
	var a_poss := 54 if away_club.tactic == "possession" else 48
	home_possession = clampi(50 + (h_poss - a_poss), 32, 68)
	events.append("0' Матч начался: %s — %s (%s)" % [home_club.name, away_club.name, home_club.stadium_name])

func _collect_match_squad(club_id: String, all_players: Dictionary) -> Array:
	var squad: Array = []
	for p_id in all_players.keys():
		var p: Player = all_players[p_id]
		if p.club_id == club_id and p.can_play_senior_official():
			squad.append(p)
	squad.sort_custom(func(a: Player, b: Player) -> bool: return a.overall > b.overall)
	return squad.slice(0, 18)

func _calculate_team_power(club: Club, squad: Array, is_home: bool, captain_id: String) -> Dictionary:
	var starting := squad.slice(0, mini(11, squad.size()))
	if starting.is_empty():
		var base := float(club.reputation)
		return {"attack": base, "defense": base}

	var total_ovr := 0.0
	var total_form := 0.0
	var total_morale := 0.0
	var captain_bonus := 0.0

	for p in starting:
		total_ovr += float(p.overall)
		total_form += float(p.form)
		total_morale += float(p.morale)
		if p.id == captain_id:
			captain_bonus = 2.5 if p.reputation >= 60 else 1.0

	var count := float(starting.size())
	var avg_ovr := total_ovr / count
	var form_mult := 0.85 + (total_form / count) / 333.0
	var morale_mult := 0.90 + (total_morale / count) / 500.0
	var home_bonus := 1.05 if is_home else 1.00
	var mod: Dictionary = TACTIC_MODIFIERS.get(club.tactic, TACTIC_MODIFIERS["balanced"])

	var base_strength := (avg_ovr + captain_bonus) * form_mult * morale_mult * home_bonus
	return {
		"attack": base_strength * float(mod["attack"]),
		"defense": base_strength * float(mod["defense"])
	}

func step_chunk(minutes_step: int = 15) -> Dictionary:
	if finished:
		return get_snapshot()

	var target_minute := mini(90, minute + minutes_step)
	while minute < target_minute:
		minute += 1
		_simulate_single_minute()

	if minute >= 90:
		finished = true
		events.append("90' Финальный свисток! Итог: %s %d:%d %s" % [home_club.name, home_goals, away_goals, away_club.name])

	return get_snapshot()

func simulate_fast() -> Dictionary:
	while not finished:
		step_chunk(15)
	return get_snapshot()

func set_home_tactic(new_tactic: String, use_offside_trap: bool) -> void:
	if TACTIC_MODIFIERS.has(new_tactic):
		home_club.tactic = new_tactic
	offside_trap_home = use_offside_trap
	events.append("%d' %s меняет тактику: %s (офсайд-ловушка: %s)" % [
		minute, home_club.name, home_club.tactic, "ВКЛ" if offside_trap_home else "ВЫКЛ"
	])

func make_home_substitution(out_idx: int, bench_idx: int) -> bool:
	if out_idx < 0 or out_idx >= 11 or bench_idx < 11 or bench_idx >= home_players.size():
		return false
	var out_p: Player = home_players[out_idx]
	var in_p: Player = home_players[bench_idx]
	home_players[out_idx] = in_p
	home_players[bench_idx] = out_p
	events.append("%d' Замена (%s): уходит %s, выходит %s" % [minute, home_club.name, out_p.full_name, in_p.full_name])
	return true

func request_captain_idea() -> String:
	if home_players.is_empty():
		return "Капитан не назначен."
	var cap: Player = home_players[0]
	var idea := "перейти на контратаки и использовать свободные зоны" if home_goals < away_goals else "уплотнить оборону и сохранить контроль темпа"
	events.append("%d' Капитан %s предлагает тренеру %s." % [minute, cap.full_name, idea])
	return "%s: «Тренер, стоит %s»" % [cap.full_name, idea]

func _simulate_single_minute() -> void:
	var h_pow := _calculate_team_power(home_club, home_players, true, captain_id_home)
	var a_pow := _calculate_team_power(away_club, away_players, false, captain_id_away)

	var h_chance := clampf((float(h_pow["attack"]) / maxf(25.0, float(a_pow["defense"]))) * 0.032, 0.008, 0.075)
	var a_chance := clampf((float(a_pow["attack"]) / maxf(25.0, float(h_pow["defense"]))) * 0.028, 0.006, 0.068)

	if randf() < h_chance:
		home_shots += 1
		if offside_trap_away and randf() < 0.24:
			events.append("%d' Офсайд у %s после искусственного офсайда соперника." % [minute, home_club.name])
		elif randf() < 0.34:
			home_goals += 1
			var scorer := _pick_scorer(home_players)
			events.append("%d' ГООООЛ! %s (%s) открывает/меняет счёт — %d:%d" % [minute, scorer, home_club.name, home_goals, away_goals])

	if randf() < a_chance:
		away_shots += 1
		if offside_trap_home and randf() < 0.24:
			events.append("%d' Искусственный офсайд %s сработал! Атака %s сорвана." % [minute, home_club.name, away_club.name])
		elif randf() < 0.32:
			away_goals += 1
			var scorer := _pick_scorer(away_players)
			events.append("%d' ГОЛ! %s (%s) забивает — %d:%d" % [minute, scorer, away_club.name, home_goals, away_goals])

func _pick_scorer(squad: Array) -> String:
	if squad.is_empty():
		return "Игрок команды"
	var attackers: Array = []
	for i in range(mini(11, squad.size())):
		var p: Player = squad[i]
		if p.position in ["ST", "LW", "RW", "CAM", "CM"]:
			attackers.append(p)
	var pool := attackers if not attackers.is_empty() else squad.slice(0, mini(11, squad.size()))
	var chosen: Player = pool[randi() % pool.size()]
	return chosen.full_name

func get_snapshot() -> Dictionary:
	return {
		"minute": minute,
		"home_name": home_club.name,
		"away_name": away_club.name,
		"home_goals": home_goals,
		"away_goals": away_goals,
		"home_shots": home_shots,
		"away_shots": away_shots,
		"home_possession": home_possession,
		"events": events.duplicate(),
		"finished": finished
	}
