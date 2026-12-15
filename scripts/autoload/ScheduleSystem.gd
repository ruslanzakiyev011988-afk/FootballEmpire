extends Node

var fixtures: Array = []

func generate_season_schedule(game_state: Node) -> void:
	fixtures.clear()
	if game_state == null or not ("clubs" in game_state) or not (game_state.clubs is Dictionary):
		return

	var by_league: Dictionary = {}
	for k in game_state.clubs.keys():
		var c = game_state.clubs[k]
		if not (c is Dictionary):
			continue
		var lid := str(c.get("league_id", "default_league"))
		if not by_league.has(lid):
			by_league[lid] = []
		by_league[lid].append(str(c.get("id", k)))

	for lid in by_league.keys():
		var team_ids: Array = by_league[lid]
		if team_ids.size() < 2:
			continue
		if team_ids.size() % 2 != 0:
			team_ids.append("__BYE__")

		var n := team_ids.size()
		var rounds := n - 1
		var half := n / 2
		var rotating: Array = team_ids.duplicate()

		for r in range(rounds):
			var week_num := r + 1
			for idx in range(half):
				var home_id := str(rotating[idx])
				var away_id := str(rotating[n - 1 - idx])
				if home_id == "__BYE__" or away_id == "__BYE__":
					continue
				var swap := (r % 2 == 1)
				fixtures.append({
					"id": "fx_%s_w%d_%d" % [lid, week_num, idx],
					"league_id": lid,
					"week": week_num,
					"home_id": away_id if swap else home_id,
					"away_id": home_id if swap else away_id,
					"played": false,
					"home_goals": 0,
					"away_goals": 0
				})

			var fixed = rotating[0]
			var tail: Array = rotating.slice(1, n)
			var last_item = tail.pop_back()
			tail.push_front(last_item)
			rotating = [fixed] + tail

func get_next_fixture_for_club(club_id: String) -> Dictionary:
	for fx in fixtures:
		if not (fx is Dictionary):
			continue
		if bool(fx.get("played", false)):
			continue
		if str(fx.get("home_id", "")) == club_id or str(fx.get("away_id", "")) == club_id:
			return fx
	return {}

func simulate_due_fixtures(game_state: Node, current_week: int) -> Array:
	var played_now: Array = []
	if game_state == null or not ("clubs" in game_state) or not (game_state.clubs is Dictionary):
		return played_now

	for fx in fixtures:
		if not (fx is Dictionary):
			continue
		if bool(fx.get("played", false)):
			continue
		if int(fx.get("week", 1)) > current_week:
			continue

		var hid := str(fx.get("home_id", ""))
		var aid := str(fx.get("away_id", ""))
		if not game_state.clubs.has(hid) or not game_state.clubs.has(aid):
			fx["played"] = true
			continue

		var hc: Dictionary = game_state.clubs[hid]
		var ac: Dictionary = game_state.clubs[aid]
		var h_rep := int(hc.get("reputation", 70)) + 2
		var a_rep := int(ac.get("reputation", 70))

		var hg := 0
		var ag := 0
		for _m in range(90):
			var hp := clampf(0.014 + float(h_rep - a_rep) * 0.0005, 0.004, 0.055)
			var ap := clampf(0.012 + float(a_rep - h_rep) * 0.0005, 0.004, 0.050)
			var roll := randf()
			if roll < hp:
				hg += 1
			elif roll < hp + ap:
				ag += 1

		fx["played"] = true
		fx["home_goals"] = hg
		fx["away_goals"] = ag
		played_now.append(fx)

		hc["played"] = int(hc.get("played", 0)) + 1
		ac["played"] = int(ac.get("played", 0)) + 1
		hc["goals_for"] = int(hc.get("goals_for", 0)) + hg
		hc["goals_against"] = int(hc.get("goals_against", 0)) + ag
		ac["goals_for"] = int(ac.get("goals_for", 0)) + ag
		ac["goals_against"] = int(ac.get("goals_against", 0)) + hg

		if hg > ag:
			hc["won"] = int(hc.get("won", 0)) + 1
			hc["points"] = int(hc.get("points", 0)) + 3
			ac["lost"] = int(ac.get("lost", 0)) + 1
		elif hg < ag:
			ac["won"] = int(ac.get("won", 0)) + 1
			ac["points"] = int(ac.get("points", 0)) + 3
			hc["lost"] = int(hc.get("lost", 0)) + 1
		else:
			hc["drawn"] = int(hc.get("drawn", 0)) + 1
			hc["points"] = int(hc.get("points", 0)) + 1
			ac["drawn"] = int(ac.get("drawn", 0)) + 1
			ac["points"] = int(ac.get("points", 0)) + 1

	return played_now
