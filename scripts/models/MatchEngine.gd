class_name MatchEngine
extends RefCounted

const TACTIC_MODIFIERS := {
	"balanced": {"attack": 1.00, "defense": 1.00, "stamina_drain": 1.00},
	"counter_attack": {"attack": 1.08, "defense": 1.03, "stamina_drain": 1.04},
	"possession": {"attack": 1.05, "defense": 1.04, "stamina_drain": 0.96},
	"pressing": {"attack": 1.12, "defense": 0.97, "stamina_drain": 1.18},
	"defensive": {"attack": 0.88, "defense": 1.14, "stamina_drain": 0.92}
}

var home_club
var away_club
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

func setup(p_home, p_away, all_players: Dictionary = {}) -> void:
	home_club = p_home if p_home != null else {"id": "home_fc", "name": "Home FC", "stadium": "Home Stadium", "tactic": "balanced", "reputation": 60}
	away_club = p_away if p_away != null else {"id": "away_fc", "name": "Away FC", "stadium": "Away Stadium", "tactic": "balanced", "reputation": 60}

	var h_id := _read_str(home_club, "id", "home_fc")
	var a_id := _read_str(away_club, "id", "away_fc")

	home_players = _collect_match_squad(h_id, all_players)
	away_players = _collect_match_squad(a_id, all_players)
	minute = 0
	home_goals = 0
	away_goals = 0
	home_shots = 0
	away_shots = 0
	finished = false
	events.clear()

	if not home_players.is_empty():
		captain_id_home = _read_str(home_players[0], "id", "")
	if not away_players.is_empty():
		captain_id_away = _read_str(away_players[0], "id", "")

	var h_tac := _read_str(home_club, "tactic", "balanced")
	var a_tac := _read_str(away_club, "tactic", "balanced")
	var h_poss := 54 if h_tac == "possession" else 48
	var a_poss := 54 if a_tac == "possession" else 48
	home_possession = clampi(50 + (h_poss - a_poss), 32, 68)

	var h_name := _read_str(home_club, "name", "Домашний клуб")
	var a_name := _read_str(away_club, "name", "Гостевой клуб")
	var stadium := _read_str(home_club, "stadium", _read_str(home_club, "stadium_name", "Стадион"))
	events.append("0' Матч начался: %s — %s (%s)" % [h_name, a_name, stadium])

func _collect_match_squad(club_id: String, all_players: Dictionary) -> Array:
	var squad: Array = []
	for p_id in all_players.keys():
		var p = all_players[p_id]
		if p == null:
			continue
		var p_club := _read_str(p, "club_id", "")
		var retired := _read_bool(p, "retired", false)
		var is_acad := _read_bool(p, "is_academy", false)
		var can_play := true
		if p is Object and p.has_method("can_play_senior_official"):
			can_play = bool(p.can_play_senior_official())
		if p_club == club_id and not retired and not is_acad and can_play:
			squad.append(p)
	squad.sort_custom(func(a, b) -> bool:
		return _read_int(a, "overall", 50) > _read_int(b, "overall", 50)
	)
	return squad.slice(0, 18)

func _calculate_team_power(club, squad: Array, is_home: bool, captain_id: String) -> Dictionary:
	var starting := squad.slice(0, mini(11, squad.size()))
	if starting.is_empty():
		var base := float(_read_int(club, "reputation", 60))
		return {"attack": base, "defense": base}

	var total_ovr := 0.0
	var total_form := 0.0
	var total_morale := 0.0
	var captain_bonus := 0.0

	for p in starting:
		total_ovr += float(_read_int(p, "overall", 60))
		total_form += float(_read_int(p, "form", 75))
		total_morale += float(_read_int(p, "morale", 75))
		if _read_str(p, "id", "") == captain_id:
			var p_rep := _read_int(p, "reputation", 50)
			captain_bonus = 2.5 if p_rep >= 60 else 1.0

	var count := float(starting.size())
	var avg_ovr := total_ovr / count
	var form_mult := 0.85 + (total_form / count) / 333.0
	var morale_mult := 0.90 + (total_morale / count) / 500.0
	var home_bonus := 1.05 if is_home else 1.00
	var tac := _read_str(club, "tactic", "balanced")
	var mod: Dictionary = TACTIC_MODIFIERS.get(tac, TACTIC_MODIFIERS["balanced"])

	var base_strength := (avg_ovr + captain_bonus) * form_mult * morale_mult * home_bonus
	return {
		"attack": base_strength * float(mod.get("attack", 1.0)),
		"defense": base_strength * float(mod.get("defense", 1.0))
	}

func step_chunk(minutes_step: int = 15) -> Dictionary:
	if finished:
		return get_snapshot()

	var target_minute := mini(90, minute + maxi(1, minutes_step))
	while minute < target_minute:
		minute += 1
		_simulate_single_minute()

	if minute >= 90:
		finished = true
		var h_name := _read_str(home_club, "name", "Домашний клуб")
		var a_name := _read_str(away_club, "name", "Гостевой клуб")
		events.append("90' Финальный свисток! Итог: %s %d:%d %s" % [h_name, home_goals, away_goals, a_name])

	return get_snapshot()

func simulate_fast() -> Dictionary:
	var guard := 0
	while not finished and guard < 20:
		step_chunk(15)
		guard += 1
	finished = true
	return get_snapshot()

func set_home_tactic(new_tactic: String, use_offside_trap: bool) -> void:
	var h_name := _read_str(home_club, "name", "Домашний клуб")
	if TACTIC_MODIFIERS.has(new_tactic):
		_write_str_safe(home_club, "tactic", new_tactic)
	offside_trap_home = use_offside_trap
	var current_tac := _read_str(home_club, "tactic", new_tactic)
	events.append("%d' %s меняет тактику: %s (офсайд-ловушка: %s)" % [
		minute, h_name, current_tac, "ВКЛ" if offside_trap_home else "ВЫКЛ"
	])

func make_home_substitution(out_idx: int, bench_idx: int) -> bool:
	if out_idx < 0 or out_idx >= 11 or bench_idx < 11 or bench_idx >= home_players.size():
		return false
	var out_p = home_players[out_idx]
	var in_p = home_players[bench_idx]
	home_players[out_idx] = in_p
	home_players[bench_idx] = out_p
	var h_name := _read_str(home_club, "name", "Домашний клуб")
	events.append("%d' Замена (%s): уходит %s, выходит %s" % [
		minute, h_name, _read_str(out_p, "full_name", "Игрок"), _read_str(in_p, "full_name", "Игрок")
	])
	return true

func request_captain_idea() -> String:
	if home_players.is_empty():
		return "Капитан не назначен."
	var cap = home_players[0]
	var cap_name := _read_str(cap, "full_name", "Капитан")
	var idea := "перейти на контратаки и использовать свободные зоны" if home_goals < away_goals else "уплотнить оборону и сохранить контроль темпа"
	events.append("%d' Капитан %s предлагает тренеру %s." % [minute, cap_name, idea])
	return "%s: «Тренер, стоит %s»" % [cap_name, idea]

func _simulate_single_minute() -> void:
	var h_pow := _calculate_team_power(home_club, home_players, true, captain_id_home)
	var a_pow := _calculate_team_power(away_club, away_players, false, captain_id_away)
	var h_name := _read_str(home_club, "name", "Домашний клуб")
	var a_name := _read_str(away_club, "name", "Гостевой клуб")

	var h_chance := clampf((float(h_pow["attack"]) / maxf(25.0, float(a_pow["defense"]))) * 0.032, 0.008, 0.075)
	var a_chance := clampf((float(a_pow["attack"]) / maxf(25.0, float(h_pow["defense"]))) * 0.028, 0.006, 0.068)

	if randf() < h_chance:
		home_shots += 1
		if offside_trap_away and randf() < 0.24:
			events.append("%d' Офсайд у %s после искусственного офсайда соперника." % [minute, h_name])
		elif randf() < 0.34:
			home_goals += 1
			var scorer := _pick_scorer(home_players)
			events.append("%d' ГООООЛ! %s (%s) открывает/меняет счёт — %d:%d" % [minute, scorer, h_name, home_goals, away_goals])

	if randf() < a_chance:
		away_shots += 1
		if offside_trap_home and randf() < 0.24:
			events.append("%d' Искусственный офсайд %s сработал! Атака %s сорвана." % [minute, h_name, a_name])
		elif randf() < 0.32:
			away_goals += 1
			var scorer := _pick_scorer(away_players)
			events.append("%d' ГОЛ! %s (%s) забивает — %d:%d" % [minute, scorer, a_name, home_goals, away_goals])

func _pick_scorer(squad: Array) -> String:
	if squad.is_empty():
		return "Игрок команды"
	var attackers: Array = []
	for i in range(mini(11, squad.size())):
		var p = squad[i]
		var pos := _read_str(p, "position", "")
		if pos in ["ST", "LW", "RW", "CAM", "CM"]:
			attackers.append(p)
	var pool := attackers if not attackers.is_empty() else squad.slice(0, mini(11, squad.size()))
	var chosen = pool[randi() % pool.size()]
	return _read_str(chosen, "full_name", "Игрок")

func get_snapshot() -> Dictionary:
	return {
		"minute": minute,
		"home_name": _read_str(home_club, "name", "Домашний клуб"),
		"away_name": _read_str(away_club, "name", "Гостевой клуб"),
		"home_goals": home_goals,
		"away_goals": away_goals,
		"home_shots": home_shots,
		"away_shots": away_shots,
		"home_possession": home_possession,
		"events": events.duplicate(),
		"finished": finished
	}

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
				return int(item.get(key))
	return default_val

func _read_bool(item, key: String, default_val: bool) -> bool:
	if item is Dictionary:
		return bool(item.get(key, default_val))
	if item is Object:
		for prop in item.get_property_list():
			if str(prop.get("name", "")) == key:
				return bool(item.get(key))
	return default_val

func _write_str_safe(item, key: String, value: String) -> void:
	if item is Dictionary:
		item[key] = value
	elif item is Object:
		for prop in item.get_property_list():
			if str(prop.get("name", "")) == key:
				item.set(key, value)
				return
