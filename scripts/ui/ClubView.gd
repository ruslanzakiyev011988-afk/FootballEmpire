extends Control

@onready var club_info_label: Label = $VBox/ClubInfoLabel
@onready var squad_list: ItemList = $VBox/SquadList
@onready var play_match_btn: Button = $VBox/ActionsRow/PlayMatchBtn
@onready var next_week_btn: Button = $VBox/ActionsRow/NextWeekBtn
@onready var save_btn: Button = $VBox/ActionsRow/SaveBtn
@onready var menu_btn: Button = $VBox/ActionsRow/MenuBtn

func _ready() -> void:
	if GameState.has_signal("state_changed") and not GameState.state_changed.is_connected(_refresh_ui):
		GameState.state_changed.connect(_refresh_ui)
	if play_match_btn:
		play_match_btn.pressed.connect(_on_play_match_pressed)
	if next_week_btn:
		next_week_btn.pressed.connect(_on_next_week_pressed)
	if save_btn:
		save_btn.pressed.connect(_on_save_pressed)
	if menu_btn:
		menu_btn.pressed.connect(_on_menu_pressed)
	_refresh_ui()

func _refresh_ui() -> void:
	var club = GameState.get_active_club() if GameState.has_method("get_active_club") else null
	if club == null:
		if club_info_label:
			club_info_label.text = "Клуб не найден. Вернись в меню и начни карьеру."
		if squad_list:
			squad_list.clear()
		return

	if club_info_label:
		club_info_label.text = "%s | Год: %d, День: %d (Нед. %d)\nБюджет: $%d | Очки: %d (%dВ-%dН-%dП)" % [
			str(club.get("name") if club is Dictionary else club.name),
			int(GameState.current_year),
			int(GameState.current_day),
			int(GameState.season_week),
			int(club.get("budget") if club is Dictionary else club.budget),
			int(club.get("points") if club is Dictionary else club.points),
			int(club.get("won") if club is Dictionary else club.won),
			int(club.get("drawn") if club is Dictionary else club.drawn),
			int(club.get("lost") if club is Dictionary else club.lost)
		]

	if squad_list:
		squad_list.clear()
		var cid := str(club.get("id") if club is Dictionary else club.id)
		var players: Array = GameState.get_club_players(cid, true) if GameState.has_method("get_club_players") else []
		for p in players:
			if p == null:
				continue
			var is_acad := bool(p.get("is_academy") if p is Dictionary else p.is_academy)
			var pos := str(p.get("position") if p is Dictionary else p.position)
			var tag := "Академия" if is_acad else pos
			squad_list.add_item("%s (%d л.) | %s | OVR %d | $%d/нед" % [
				str(p.get("full_name") if p is Dictionary else p.full_name),
				int(p.get("age") if p is Dictionary else p.age),
				tag,
				int(p.get("overall") if p is Dictionary else p.overall),
				int(p.get("wage") if p is Dictionary else p.wage)
			])

func _on_play_match_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/MatchView.tscn")

func _on_next_week_pressed() -> void:
	if GameState.has_method("advance_days"):
		GameState.advance_days(7)
	_refresh_ui()

func _on_save_pressed() -> void:
	if SaveSystem.has_method("save_game"):
		SaveSystem.save_game(GameState)
	_refresh_ui()

func _on_menu_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
