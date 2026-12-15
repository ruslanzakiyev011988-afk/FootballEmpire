extends Node

static func advance_world_year(game_state: Node) -> void:
	for p_id in game_state.players.keys():
		var p: Player = game_state.players[p_id]
		p.advance_year()

	for c_id in game_state.clubs.keys():
		var club: Club = game_state.clubs[c_id]
		_promote_ready_youth(club, game_state.players)
		_maybe_generate_youth_prospect(club, game_state.players)

	var country_ids: Array = []
	for c_dict in game_state.countries:
		country_ids.append(str(c_dict.get("id", "ESP")))

	if game_state.current_year % 4 == 0 and country_ids.size() >= 2:
		NationsAndWorldCup.simulate_tournament(country_ids, game_state.players, "World Cup %d" % game_state.current_year)

static func _promote_ready_youth(club: Club, all_players: Dictionary) -> void:
	for p_id in all_players.keys():
		var p: Player = all_players[p_id]
		if p.club_id == club.id and p.is_academy and p.age >= 17 and not p.retired:
			p.is_academy = false

static func _maybe_generate_youth_prospect(club: Club, all_players: Dictionary) -> void:
	if randf() > clampf(0.25 + float(club.academy_level) * 0.12, 0.25, 0.90):
		return

	var first_names := ["Leo", "Thiago", "Enzo", "Milan", "Arda", "Rafael", "Luka", "Samir", "Jonas", "Noel"]
	var last_names := ["Mendez", "Costa", "Vance", "Kovac", "Aliyev", "Weber", "Sato", "Ramos", "Lind", "Moretti"]
	var positions := ["ST", "LW", "RW", "CM", "CDM", "CB", "LB", "RB", "GK"]

	var p := Player.new()
	p.id = "youth_%s_%d_%d" % [club.id, randi() % 9999, randi() % 999]
	p.full_name = "%s %s" % [first_names[randi() % first_names.size()], last_names[randi() % last_names.size()]]
	p.age = randi_range(12, 16)
	p.nationality = club.country_id
	p.club_id = club.id
	p.position = positions[randi() % positions.size()]
	p.overall = clampi(38 + club.academy_level * 3 + randi_range(-4, 5), 35, 68)
	p.potential = clampi(p.overall + club.academy_level * 4 + randi_range(4, 18), p.overall, 96)
	p.talent_factor = clampf(randf_range(0.2, 0.95), 0.1, 1.0)
	p.morale = 80
	p.form = 75
	p.wage = 500 if p.age < 16 else 2500
	p.market_value = maxi(50000, p.potential * p.potential * 1500)
	p.is_academy = true
	p.attributes = {
		"pace": clampi(p.overall + randi_range(-5, 8), 30, 90),
		"finishing": clampi(p.overall + randi_range(-8, 6), 25, 90),
		"passing": clampi(p.overall + randi_range(-5, 7), 30, 90),
		"defending": clampi(p.overall + randi_range(-8, 6), 25, 90),
		"stamina": clampi(p.overall + randi_range(-4, 7), 35, 90)
	}
	all_players[p.id] = p
