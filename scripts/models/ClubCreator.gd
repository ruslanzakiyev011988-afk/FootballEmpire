class_name ClubCreator
extends RefCounted

static func create_custom_club(
	club_name: String,
	country_id: String,
	league_id: String,
	city: String = "Новый город",
	stadium_name: String = "",
	starting_budget: int = 15000000,
	reputation: int = 68,
	owner_equity_percent: float = 51.0
) -> Dictionary:
	var clean_name := club_name.strip_edges()
	if clean_name.is_empty():
		clean_name = "Empire United"

	var slug := _make_slug(clean_name)
	var club_id := "custom_" + slug + "_" + str(randi() % 900 + 100)

	var club := Club.new()
	club.id = club_id
	club.name = clean_name
	club.country_id = country_id
	club.league_id = league_id
	club.city = city.strip_edges() if not city.strip_edges().is_empty() else "Столица"
	club.stadium_name = stadium_name.strip_edges() if not stadium_name.strip_edges().is_empty() else (clean_name + " Arena")
	club.stadium_capacity = clampi(starting_budget / 700, 5000, 90000)
	club.reputation = clampi(reputation, 35, 95)
	club.budget = max(500000, starting_budget)
	club.owner_equity_percent = clampf(owner_equity_percent, 0.0, 100.0)
	club.academy_level = clampi(reputation / 20, 1, 5)
	club.training_level = clampi(reputation / 20, 1, 5)
	club.tactic = "balanced"
	club.goals = ["Выстроить стабильный состав", "Укрепить финансы клуба", "Побороться за повышение в классе"]

	var starter_players: Array = _generate_starter_squad(club_id, country_id, club.reputation)
	return {
		"club": club,
		"players": starter_players
	}

static func _generate_starter_squad(club_id: String, country_id: String, rep: int) -> Array:
	var positions := ["GK", "LB", "CB", "CB", "RB", "CDM", "CM", "CM", "LW", "RW", "ST", "CM", "CB", "ST"]
	var first_names := ["Lucas", "Mateo", "Liam", "Noah", "Dani", "Marco", "Rayan", "Alex", "Hugo", "Enzo"]
	var last_names := ["Silva", "Vega", "Keller", "Moreau", "Rossi", "Alvarez", "Bauer", "Costa", "Novak", "Gomez"]
	var squad: Array = []

	for i in range(positions.size()):
		var p := Player.new()
		p.id = "%s_p_%d_%d" % [club_id, i, randi() % 999]
		p.full_name = "%s %s" % [first_names[randi() % first_names.size()], last_names[randi() % last_names.size()]]
		p.age = randi_range(17, 32)
		p.nationality = country_id
		p.club_id = club_id
		p.position = positions[i]
		p.overall = clampi(rep + randi_range(-8, 4), 45, 90)
		p.potential = clampi(p.overall + randi_range(0, 12), p.overall, 95)
		p.talent_factor = randf_range(0.25, 0.85)
		p.morale = 75
		p.form = 75
		p.wage = max(2000, p.overall * 1400)
		p.market_value = max(100000, p.overall * p.overall * 3500)
		p.is_academy = false
		p.attributes = {
			"pace": clampi(p.overall + randi_range(-6, 6), 30, 95),
			"finishing": clampi(p.overall + randi_range(-10, 6), 25, 95),
			"passing": clampi(p.overall + randi_range(-6, 6), 30, 95),
			"defending": clampi(p.overall + randi_range(-10, 6), 25, 95),
			"stamina": clampi(p.overall + randi_range(-5, 6), 35, 95)
		}
		squad.append(p)

	return squad

static func _make_slug(text: String) -> String:
	var out := ""
	for ch in text.to_lower():
		if (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9"):
			out += ch
		elif ch == " " or ch == "_":
			out += "_"
	return out if not out.is_empty() else "club"
