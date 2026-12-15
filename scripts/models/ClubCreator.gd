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
	var resolved_city := city.strip_edges() if not city.strip_edges().is_empty() else "Столица"
	var resolved_stadium := stadium_name.strip_edges() if not stadium_name.strip_edges().is_empty() else (clean_name + " Arena")
	var resolved_cap := clampi(starting_budget / 700, 5000, 90000)
	var resolved_rep := clampi(reputation, 35, 95)
	var resolved_budget := maxi(500000, starting_budget)
	var resolved_equity := clampf(owner_equity_percent, 0.0, 100.0)
	var resolved_acad := clampi(resolved_rep / 20, 1, 5)
	var resolved_train := clampi(resolved_rep / 20, 1, 5)
	var goals := ["Выстроить стабильный состав", "Укрепить финансы клуба", "Побороться за повышение в классе"]

	var club = _build_club_object(
		club_id, clean_name, country_id, league_id, resolved_city,
		resolved_stadium, resolved_cap, resolved_rep, resolved_budget,
		resolved_equity, resolved_acad, resolved_train, goals
	)
	var starter_players: Array = _generate_starter_squad(club_id, country_id, resolved_rep)
	return {
		"club": club,
		"players": starter_players
	}

static func _build_club_object(
	p_id: String,
	p_name: String,
	p_country: String,
	p_league: String,
	p_city: String,
	p_stadium: String,
	p_cap: int,
	p_rep: int,
	p_budget: int,
	p_equity: float,
	p_acad: int,
	p_train: int,
	p_goals: Array
):
	if ClassDB.class_exists("Club"):
		var c = ClassDB.instantiate("Club")
		if c != null:
			_set_prop_safe(c, "id", p_id)
			_set_prop_safe(c, "name", p_name)
			_set_prop_safe(c, "country_id", p_country)
			_set_prop_safe(c, "league_id", p_league)
			_set_prop_safe(c, "city", p_city)
			_set_prop_safe(c, "stadium", p_stadium)
			_set_prop_safe(c, "stadium_name", p_stadium)
			_set_prop_safe(c, "stadium_capacity", p_cap)
			_set_prop_safe(c, "reputation", p_rep)
			_set_prop_safe(c, "budget", p_budget)
			_set_prop_safe(c, "owner_equity_percent", p_equity)
			_set_prop_safe(c, "academy_level", p_acad)
			_set_prop_safe(c, "training_level", p_train)
			_set_prop_safe(c, "tactic", "balanced")
			_set_prop_safe(c, "goals", p_goals)
			return c

	return {
		"id": p_id,
		"name": p_name,
		"country_id": p_country,
		"league_id": p_league,
		"city": p_city,
		"stadium": p_stadium,
		"stadium_name": p_stadium,
		"stadium_capacity": p_cap,
		"reputation": p_rep,
		"budget": p_budget,
		"owner_equity_percent": p_equity,
		"academy_level": p_acad,
		"training_level": p_train,
		"tactic": "balanced",
		"goals": p_goals,
		"points": 0,
		"won": 0,
		"drawn": 0,
		"lost": 0,
		"played": 0,
		"goals_for": 0,
		"goals_against": 0
	}

static func _generate_starter_squad(club_id: String, country_id: String, rep: int) -> Array:
	var positions := ["GK", "LB", "CB", "CB", "RB", "CDM", "CM", "CM", "LW", "RW", "ST", "CM", "CB", "ST"]
	var first_names := ["Lucas", "Mateo", "Liam", "Noah", "Dani", "Marco", "Rayan", "Alex", "Hugo", "Enzo"]
	var last_names := ["Silva", "Vega", "Keller", "Moreau", "Rossi", "Alvarez", "Bauer", "Costa", "Novak", "Gomez"]
	var squad: Array = []

	for i in range(positions.size()):
		var p_id := "%s_p_%d_%d" % [club_id, i, randi() % 999]
		var full_name := "%s %s" % [first_names[randi() % first_names.size()], last_names[randi() % last_names.size()]]
		var age := randi_range(17, 32)
		var pos := str(positions[i])
		var ovr := clampi(rep + randi_range(-8, 4), 45, 90)
		var pot := clampi(ovr + randi_range(0, 12), ovr, 95)
		var talent := randf_range(0.25, 0.85)
		var wage := maxi(2000, ovr * 1400)
		var val := maxi(100000, ovr * ovr * 3500)
		var attrs := {
			"pace": clampi(ovr + randi_range(-6, 6), 30, 95),
			"finishing": clampi(ovr + randi_range(-10, 6), 25, 95),
			"passing": clampi(ovr + randi_range(-6, 6), 30, 95),
			"defending": clampi(ovr + randi_range(-10, 6), 25, 95),
			"stamina": clampi(ovr + randi_range(-5, 6), 35, 95)
		}

		if ClassDB.class_exists("Player"):
			var p = ClassDB.instantiate("Player")
			if p != null:
				_set_prop_safe(p, "id", p_id)
				_set_prop_safe(p, "full_name", full_name)
				_set_prop_safe(p, "age", age)
				_set_prop_safe(p, "nationality", country_id)
				_set_prop_safe(p, "club_id", club_id)
				_set_prop_safe(p, "position", pos)
				_set_prop_safe(p, "overall", ovr)
				_set_prop_safe(p, "potential", pot)
				_set_prop_safe(p, "talent_factor", talent)
				_set_prop_safe(p, "morale", 75)
				_set_prop_safe(p, "form", 75)
				_set_prop_safe(p, "wage", wage)
				_set_prop_safe(p, "market_value", val)
				_set_prop_safe(p, "is_academy", false)
				_set_prop_safe(p, "retired", false)
				_set_prop_safe(p, "attributes", attrs)
				squad.append(p)
				continue

		squad.append({
			"id": p_id,
			"full_name": full_name,
			"age": age,
			"nationality": country_id,
			"club_id": club_id,
			"position": pos,
			"overall": ovr,
			"potential": pot,
			"talent_factor": talent,
			"morale": 75,
			"form": 75,
			"wage": wage,
			"market_value": val,
			"is_academy": false,
			"retired": false,
			"attributes": attrs
		})

	return squad

static func _set_prop_safe(obj: Object, prop_name: String, value) -> void:
	for prop in obj.get_property_list():
		if str(prop.get("name", "")) == prop_name:
			obj.set(prop_name, value)
			return

static func _make_slug(text: String) -> String:
	var out := ""
	for ch in text.to_lower():
		if (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9"):
			out += ch
		elif ch == " " or ch == "_":
			out += "_"
	return out if not out.is_empty() else "club"
