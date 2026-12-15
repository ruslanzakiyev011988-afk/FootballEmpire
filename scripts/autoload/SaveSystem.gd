extends Node

const SAVE_PATH := "user://football_empire_save.json"

func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)

func save_game(game_state: Node) -> bool:
	if game_state == null:
		return false

	var payload := {
		"mode": str(game_state.mode) if "mode" in game_state else "club_owner",
		"coach_name": str(game_state.coach_name) if "coach_name" in game_state else "Главный тренер",
		"active_league_id": str(game_state.active_league_id) if "active_league_id" in game_state else "eng_1",
		"active_club_id": str(game_state.active_club_id) if "active_club_id" in game_state else "",
		"current_year": int(game_state.current_year) if "current_year" in game_state else 2026,
		"current_day": int(game_state.current_day) if "current_day" in game_state else 1,
		"season_week": int(game_state.season_week) if "season_week" in game_state else 1,
		"leagues": game_state.leagues if ("leagues" in game_state and game_state.leagues is Array) else [],
		"clubs": game_state.clubs if ("clubs" in game_state and game_state.clubs is Dictionary) else {},
		"players": game_state.players if ("players" in game_state and game_state.players is Dictionary) else {},
		"transfer_market": game_state.transfer_market if ("transfer_market" in game_state and game_state.transfer_market is Array) else []
	}

	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(payload))
	return true

func load_game(game_state: Node) -> bool:
	if game_state == null or not FileAccess.file_exists(SAVE_PATH):
		return false

	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return false
	var parsed = JSON.parse_string(file.get_as_text())
	if not (parsed is Dictionary):
		return false

	if "mode" in game_state:
		game_state.mode = str(parsed.get("mode", "club_owner"))
	if "coach_name" in game_state:
		game_state.coach_name = str(parsed.get("coach_name", "Главный тренер"))
	if "active_league_id" in game_state:
		game_state.active_league_id = str(parsed.get("active_league_id", "eng_1"))
	if "active_club_id" in game_state:
		game_state.active_club_id = str(parsed.get("active_club_id", ""))
	if "current_year" in game_state:
		game_state.current_year = int(parsed.get("current_year", 2026))
	if "current_day" in game_state:
		game_state.current_day = int(parsed.get("current_day", 1))
	if "season_week" in game_state:
		game_state.season_week = int(parsed.get("season_week", 1))

	if parsed.has("leagues") and parsed["leagues"] is Array and not parsed["leagues"].is_empty() and "leagues" in game_state:
		game_state.leagues = parsed["leagues"].duplicate(true)
	if parsed.has("clubs") and parsed["clubs"] is Dictionary and not parsed["clubs"].is_empty() and "clubs" in game_state:
		game_state.clubs = parsed["clubs"].duplicate(true)
	if parsed.has("players") and parsed["players"] is Dictionary and not parsed["players"].is_empty() and "players" in game_state:
		game_state.players = parsed["players"].duplicate(true)
	if parsed.has("transfer_market") and parsed["transfer_market"] is Array and "transfer_market" in game_state:
		game_state.transfer_market = parsed["transfer_market"].duplicate(true)

	if game_state.has_method("ensure_world_ready"):
		game_state.ensure_world_ready(false)
	if game_state.has_signal("state_changed"):
		game_state.emit_signal("state_changed")
	return true
