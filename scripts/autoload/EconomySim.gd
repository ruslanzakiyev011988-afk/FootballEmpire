extends Node

static func process_weekly_finances(game_state: Node) -> void:
	for c_id in game_state.clubs.keys():
		var club: Club = game_state.clubs[c_id]
		var weekly_wage := 0
		for p_id in game_state.players.keys():
			var p: Player = game_state.players[p_id]
			if p.club_id == club.id and not p.retired:
				weekly_wage += p.wage

		var stadium_income := int(round(float(club.stadium_capacity) * (float(club.reputation) / 100.0) * 14.0))
		var sponsor_income := club.reputation * 18000
		var facility_upkeep := (club.academy_level + club.training_level) * 45000

		var net_change := stadium_income + sponsor_income - weekly_wage - facility_upkeep
		club.budget += net_change

		_process_transfer_list(club, game_state.players)

static func _process_transfer_list(club: Club, all_players: Dictionary) -> void:
	if club.transfer_listed_player_ids.is_empty():
		return

	var remaining: Array = []
	for p_id in club.transfer_listed_player_ids:
		var id_str := str(p_id)
		if not all_players.has(id_str):
			continue
		var p: Player = all_players[id_str]
		if p.club_id != club.id or p.retired:
			continue

		# Небольшой еженедельный шанс получить предложение на игрока из трансфер-листа
		if randf() < 0.14:
			var fee := maxi(100000, int(round(float(p.market_value) * randf_range(0.85, 1.15))))
			club.budget += fee
			p.club_id = "free_agents"
			p.morale = clampi(p.morale + 5, 1, 100)
		else:
			remaining.append(id_str)

	club.transfer_listed_player_ids = remaining
