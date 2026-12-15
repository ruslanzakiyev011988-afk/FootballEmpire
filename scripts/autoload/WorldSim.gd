extends Node

func advance_world_year(game_state: Node) -> void:
	if game_state == null:
		return

	if "players" in game_state and game_state.players is Dictionary:
		for k in game_state.players.keys():
			var p = game_state.players[k]
			if not (p is Dictionary):
				continue
			if bool(p.get("retired", false)):
				continue
			var age := int(p.get("age", 20)) + 1
			p["age"] = age
			var ovr := int(p.get("overall", 65))
			var pot := int(p.get("potential", 80))
			if age <= 23 and ovr < pot and randf() < 0.55:
				p["overall"] = ovr + 1
			elif age >= 32 and ovr > 50 and randf() < 0.45:
				p["overall"] = ovr - 1
			if age >= 37 and randf() < 0.5:
				p["retired"] = true

	if "clubs" in game_state and game_state.clubs is Dictionary:
		for cid in game_state.clubs.keys():
			var c = game_state.clubs[cid]
			if c is Dictionary:
				c["points"] = 0
				c["won"] = 0
				c["drawn"] = 0
				c["lost"] = 0
				c["played"] = 0
				c["goals_for"] = 0
				c["goals_against"] = 0
