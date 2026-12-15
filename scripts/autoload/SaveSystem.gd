extends Node

const SAVE_PATH := "user://save_career.json"

func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)

func save_game(game_state: Node) -> bool:
	var clubs_arr: Array = []
	for c_id in game_state.clubs.keys():
		var c: Club = game_state.clubs[c_id]
		clubs_arr.append(c.to_dict())

	var players_arr: Array = []
	for p_id in game_state.players.keys():
		var p: Player = game_state.players[p_id]
		players_arr.append(p.to_dict())

	var payload := {
		"mode": game_state.mode,
		"coach_name": game_state.coach_name,
		"active_club_id": game_state.active_club_id,
		"current_year": game_state.current_year,
		"current_day": game_state.current_day,
		"season_week": game_state.season_week,
		"clubs": clubs_arr,
		"players": players_arr
	}

	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(payload, "\t"))
	return true

func load_game(game_state: Node) -> bool:
	if not has_save():
		return false
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return false
	var parsed = JSON.parse_string(file.get_as_text())
	if not (parsed is Dictionary):
		return false

	game_state.mode = str(parsed.get("mode", "club_owner"))
	game_state.coach_name = str(parsed.get("coach_name", "Главный тренер"))
	game_state.active_club_id = str(parsed.get("active_club_id", "real_madrid"))
	game_state.current_year = int(parsed.get("current_year", 2026))
	game_state.current_day = int(parsed.get("current_day", 1))
	game_state.season_week = int(parsed.get("season_week", 1))

	game_state.clubs.clear()
	for c_data in parsed.get("clubs", []):
		if c_data is Dictionary:
			var club := Club.from_dict(c_data)
			game_state.clubs[club.id] = club

	game_state.players.clear()
	for p_data in parsed.get("players", []):
		if p_data is Dictionary:
			var player := Player.from_dict(p_data)
			game_state.players[player.id] = player

	if not game_state.clubs.has(game_state.active_club_id) and not game_state.clubs.is_empty():
		game_state.active_club_id = str(game_state.clubs.keys()[0])

	game_state.emit_signal("state_changed")
	return true
