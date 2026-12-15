class_name Player
extends RefCounted

var id: String = ""
var full_name: String = ""
var age: int = 18
var nationality: String = "ESP"
var club_id: String = ""
var position: String = "CM"
var overall: int = 60
var potential: int = 70
var talent_factor: float = 0.5
var morale: int = 75
var form: int = 75
var wage: int = 5000
var market_value: int = 500000
var is_academy: bool = false
var retired: bool = false
var attributes: Dictionary = {
	"pace": 60,
	"finishing": 60,
	"passing": 60,
	"defending": 60,
	"stamina": 60
}

static func from_dict(data: Dictionary) -> Player:
	var p := Player.new()
	p.id = str(data.get("id", ""))
	p.full_name = str(data.get("name", data.get("full_name", "Player")))
	p.age = clampi(int(data.get("age", 18)), 12, 50)
	p.nationality = str(data.get("nationality", "ESP"))
	p.club_id = str(data.get("club_id", ""))
	p.position = str(data.get("position", "CM"))
	p.overall = clampi(int(data.get("overall", 60)), 1, 99)
	p.potential = clampi(int(data.get("potential", p.overall)), p.overall, 99)
	p.talent_factor = clampf(float(data.get("talent_factor", 0.5)), 0.05, 1.0)
	p.morale = clampi(int(data.get("morale", 75)), 1, 100)
	p.form = clampi(int(data.get("form", 75)), 1, 100)
	p.wage = max(0, int(data.get("wage", 5000)))
	p.market_value = max(0, int(data.get("market_value", 500000)))
	p.is_academy = bool(data.get("is_academy", p.age < 17))
	p.retired = bool(data.get("retired", false))

	var attrs: Dictionary = data.get("attributes", {})
	for key in ["pace", "finishing", "passing", "defending", "stamina"]:
		p.attributes[key] = clampi(int(attrs.get(key, p.overall)), 1, 99)
	return p

func to_dict() -> Dictionary:
	return {
		"id": id,
		"name": full_name,
		"age": age,
		"nationality": nationality,
		"club_id": club_id,
		"position": position,
		"overall": overall,
		"potential": potential,
		"talent_factor": talent_factor,
		"morale": morale,
		"form": form,
		"wage": wage,
		"market_value": market_value,
		"is_academy": is_academy,
		"retired": retired,
		"attributes": attributes.duplicate()
	}

func can_play_senior_official() -> bool:
	return not retired and age >= 16 and not is_academy

func advance_year() -> void:
	if retired:
		return
	age += 1
	if age >= 17 and is_academy:
		is_academy = false

	if age < 23:
		var gain := int(round(randf_range(0.5, 3.0) * (0.4 + talent_factor)))
		if overall < potential:
			overall = mini(potential, overall + max(1, gain))
	elif age > 30:
		var decline := 1 if age < 35 else 2
		if age >= 40 and talent_factor < 0.75:
			decline += 1
		overall = maxi(35, overall - decline)

	market_value = maxi(5000, int(round(float(overall * overall) * 4500.0 * (0.65 + talent_factor * 0.6))))

	if age >= 50 or (age >= 38 and overall < 55 and talent_factor < 0.8):
		retired = true
