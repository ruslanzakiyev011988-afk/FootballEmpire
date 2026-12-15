class_name NationsAndWorldCup
extends RefCounted

static func build_national_squad(country_id: String, all_players: Dictionary, max_size: int = 23) -> Array:
	var candidates: Array = []
	for p_id in all_players.keys():
		var p: Player = all_players[p_id]
		if p.nationality == country_id and p.can_play_senior_official():
			candidates.append(p)
	candidates.sort_custom(func(a: Player, b: Player) -> bool:
		return (a.overall * 0.75 + a.form * 0.25) > (b.overall * 0.75 + b.form * 0.25)
	)
	return candidates.slice(0, mini(max_size, candidates.size()))

static func simulate_tournament(country_ids: Array, all_players: Dictionary, tournament_name: String = "World Cup") -> Dictionary:
	if country_ids.is_empty():
		return {"tournament": tournament_name, "winner": "", "matches": []}

	var participants := country_ids.duplicate()
	if participants.size() % 2 != 0:
		participants.append(participants[0])

	var matches_log: Array = []
	var round_num := 1

	while participants.size() > 1:
		var next_round: Array = []
		for i in range(0, participants.size(), 2):
			var c_a: String = participants[i]
			var c_b: String = participants[i + 1]
			var squad_a := build_national_squad(c_a, all_players, 11)
			var squad_b := build_national_squad(c_b, all_players, 11)

			var power_a := _avg_power(squad_a) + randf_range(-5.0, 5.0)
			var power_b := _avg_power(squad_b) + randf_range(-5.0, 5.0)

			var goals_a := maxi(0, int(round(power_a / 26.0)) + (randi() % 2))
			var goals_b := maxi(0, int(round(power_b / 26.0)) + (randi() % 2))

			if goals_a == goals_b:
				if power_a >= power_b:
					goals_a += 1
				else:
					goals_b += 1

			var winner := c_a if goals_a > goals_b else c_b
			next_round.append(winner)
			matches_log.append({
				"round": round_num,
				"home": c_a,
				"away": c_b,
				"score": "%d:%d" % [goals_a, goals_b],
				"winner": winner
			})
		participants = next_round
		round_num += 1

	return {
		"tournament": tournament_name,
		"winner": participants[0],
		"matches": matches_log
	}

static func _avg_power(squad: Array) -> float:
	if squad.is_empty():
		return 55.0
	var sum := 0.0
	for p in squad:
		sum += float(p.overall)
	return sum / float(squad.size())
