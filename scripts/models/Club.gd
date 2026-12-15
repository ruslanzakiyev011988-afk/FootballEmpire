class_name Club
extends RefCounted

var id: String = ""
var name: String = ""
var country_id: String = "ESP"
var league_id: String = "ESP_D1"
var city: String = ""
var stadium_name: String = ""
var stadium_capacity: int = 20000
var reputation: int = 70
var budget: int = 10000000
var owner_equity_percent: float = 0.0
var academy_level: int = 2
var training_level: int = 2
var tactic: String = "balanced"
var training_focus: Array = ["stamina", "passing"]
var transfer_listed_player_ids: Array = []
var goals: Array = []
var played: int = 0
var won: int = 0
var drawn: int = 0
var lost: int = 0
var goals_for: int = 0
var goals_against: int = 0
var points: int = 0

static func from_dict(data: Dictionary) -> Club:
	var c := Club.new()
	c.id = str(data.get("id", ""))
	c.name = str(data.get("name", "Club"))
	c.country_id = str(data.get("country_id", "ESP"))
	c.league_id = str(data.get("league_id", "ESP_D1"))
	c.city = str(data.get("city", ""))
	c.stadium_name = str(data.get("stadium", data.get("stadium_name", c.name + " Stadium")))
	c.stadium_capacity = max(1000, int(data.get("stadium_capacity", 20000)))
	c.reputation = clampi(int(data.get("reputation", 70)), 1, 99)
	c.budget = int(data.get("budget", 10000000))
	c.owner_equity_percent = clampf(float(data.get("owner_equity_percent", 0.0)), 0.0, 100.0)
	c.academy_level = clampi(int(data.get("academy_level", 2)), 1, 10)
	c.training_level = clampi(int(data.get("training_level", 2)), 1, 10)
	c.tactic = str(data.get("tactic", "balanced"))
	c.training_focus = data.get("training_focus", ["stamina", "passing"]).duplicate()
	c.transfer_listed_player_ids = data.get("transfer_listed_player_ids", []).duplicate()
	c.goals = data.get("goals", []).duplicate()
	c.played = int(data.get("played", 0))
	c.won = int(data.get("won", 0))
	c.drawn = int(data.get("drawn", 0))
	c.lost = int(data.get("lost", 0))
	c.goals_for = int(data.get("goals_for", 0))
	c.goals_against = int(data.get("goals_against", 0))
	c.points = int(data.get("points", 0))
	return c

func to_dict() -> Dictionary:
	return {
		"id": id,
		"name": name,
		"country_id": country_id,
		"league_id": league_id,
		"city": city,
		"stadium": stadium_name,
		"stadium_capacity": stadium_capacity,
		"reputation": reputation,
		"budget": budget,
		"owner_equity_percent": owner_equity_percent,
		"academy_level": academy_level,
		"training_level": training_level,
		"tactic": tactic,
		"training_focus": training_focus.duplicate(),
		"transfer_listed_player_ids": transfer_listed_player_ids.duplicate(),
		"goals": goals.duplicate(),
		"played": played,
		"won": won,
		"drawn": drawn,
		"lost": lost,
		"goals_for": goals_for,
		"goals_against": goals_against,
		"points": points
	}
