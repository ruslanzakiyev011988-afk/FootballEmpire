extends Node

func process_weekly_finances(game_state: Node) -> void:
	if game_state == null or not ("clubs" in game_state) or not (game_state.clubs is Dictionary):
		return

	var wages_by_club: Dictionary = {}
	if "players" in game_state and game_state.players is Dictionary:
		for k in game_state.players.keys():
			var p = game_state.players[k]
			if p is Dictionary and not bool(p.get("retired", false)):
				var cid := str(p.get("club_id", ""))
				wages_by_club[cid] = int(wages_by_club.get(cid, 0)) + int(p.get("wage", 1500))

	for cid in game_state.clubs.keys():
		var c = game_state.clubs[cid]
		if not (c is Dictionary):
			continue
		var rep := int(c.get("reputation", 70))
		var cap := int(c.get("stadium_capacity", 25000))
		var income := int(round(float(cap) * 4.5 + float(rep) * 18000.0))
		var wages := int(wages_by_club.get(str(cid), 35000))
		var delta := income - wages
		c["budget"] = int(c.get("budget", 0)) + delta
